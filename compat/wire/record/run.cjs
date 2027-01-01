'use strict';

// Runs the original Bruno CLI (commit 820a6da8d) over compat/wire/cases/ on Colab
// and records one golden file per case under compat/wire/goldens/.
//
// Usage (on Colab Linux only):
//   node compat/wire/record/run.cjs <bruno-root> [cases-dir] [out-dir]

const fs = require('node:fs');
const path = require('node:path');
const { spawn, execFileSync } = require('node:child_process');
const { startCaptureServers } = require('./server.cjs');

const EXPECTED_COMMIT = '820a6da8d';
const CRLF2 = Buffer.from('\r\n\r\n');

function walkCases(rootDir, relDir = '') {
  const fullDir = relDir ? path.join(rootDir, relDir) : rootDir;
  const entries = fs.readdirSync(fullDir, { withFileTypes: true })
    .sort((a, b) => (a.name < b.name ? -1 : a.name > b.name ? 1 : 0));
  const found = [];
  for (const entry of entries) {
    const rel = relDir ? `${relDir}/${entry.name}` : entry.name;
    if (entry.isDirectory()) {
      if (relDir === '' && ['environments', 'fixtures', '.git', 'node_modules'].includes(entry.name)) {
        continue;
      }
      found.push(...walkCases(rootDir, rel));
    } else if (entry.isFile() && entry.name.endsWith('.bru')) {
      if (entry.name === 'collection.bru' || entry.name === 'folder.bru') continue;
      found.push(rel);
    }
  }
  return found;
}

function normalizePorts(raw, primaryPort, otherPort) {
  const split = raw.indexOf(CRLF2);
  if (split <= 0) {
    throw new Error('Captured request has no CRLFCRLF header terminator');
  }
  let head = raw.subarray(0, split).toString('latin1');
  head = head
    .replaceAll(`127.0.0.1:${primaryPort}`, '127.0.0.1:<port>')
    .replaceAll(`localhost:${otherPort}`, 'localhost:<other-port>')
    .replaceAll(`127.0.0.1:${otherPort}`, '127.0.0.1:<other-port>');
  return Buffer.concat([Buffer.from(head, 'latin1'), raw.subarray(split)]);
}

function encodeGolden(caseName, hops) {
  const chunks = [
    Buffer.from(`# source: recorded Bruno CLI ${EXPECTED_COMMIT}\n`, 'utf8'),
    Buffer.from(`# case: ${caseName}\n`, 'utf8'),
    Buffer.from(`# hops: ${hops.length}\n`, 'utf8')
  ];
  for (let i = 0; i < hops.length; i++) {
    chunks.push(Buffer.from(`--- hop ${i} len ${hops[i].length} ---\n`, 'utf8'));
    chunks.push(hops[i]);
    chunks.push(Buffer.from('\n', 'utf8'));
  }
  return Buffer.concat(chunks);
}

function runBruCase(bruBin, casesDir, relBru, primaryPort, otherPort) {
  return new Promise((resolve) => {
    const args = [
      bruBin,
      'run',
      relBru,
      '--env',
      'local',
      '--env-var',
      `host=http://127.0.0.1:${primaryPort}`,
      '--env-var',
      `host_bare=127.0.0.1:${primaryPort}`,
      '--env-var',
      `other_host=http://localhost:${otherPort}`,
      '--noproxy',
      '--disable-cookies'
    ];
    const nodeOpts = [process.env.NODE_OPTIONS || '', '--dns-result-order=ipv4first']
      .filter(Boolean)
      .join(' ');
    const child = spawn(process.execPath, args, {
      cwd: casesDir,
      env: {
        ...process.env,
        NO_PROXY: '*',
        no_proxy: '*',
        HTTP_PROXY: '',
        HTTPS_PROXY: '',
        http_proxy: '',
        https_proxy: '',
        NODE_OPTIONS: nodeOpts
      },
      stdio: ['ignore', 'pipe', 'pipe']
    });

    let stdout = '';
    let stderr = '';
    child.stdout.on('data', (d) => { stdout += d.toString('utf8'); });
    child.stderr.on('data', (d) => { stderr += d.toString('utf8'); });

    let settled = false;
    const done = (result) => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      resolve(result);
    };

    const timer = setTimeout(() => {
      child.kill('SIGKILL');
    }, 30000);

    child.on('error', (err) => {
      done({ code: -1, signal: null, stdout, stderr: `${stderr}\n${err.message}` });
    });

    child.on('close', (code, signal) => {
      done({ code, signal, stdout, stderr });
    });
  });
}

function verifyBrunoCommit(brunoRoot) {
  try {
    const head = execFileSync('git', ['-C', brunoRoot, 'rev-parse', 'HEAD'], { encoding: 'utf8' }).trim();
    if (!head.startsWith(EXPECTED_COMMIT)) {
      throw new Error(`Expected Bruno commit ${EXPECTED_COMMIT}*, got ${head}`);
    }
    return head;
  } catch (err) {
    if (process.env.WIRE_SKIP_COMMIT_CHECK === '1') {
      return `unverified (${err.message})`;
    }
    throw err;
  }
}

async function main() {
  const brunoRoot = path.resolve(process.argv[2] || '/content/bruno-wire');
  const casesDir = path.resolve(process.argv[3] || path.join(__dirname, '..', 'cases'));
  const outDir = path.resolve(process.argv[4] || path.join(__dirname, '..', 'goldens'));

  const bruBin = path.join(brunoRoot, 'packages', 'bruno-cli', 'bin', 'bru.js');
  if (!fs.existsSync(bruBin)) {
    throw new Error(`Bruno CLI not found at ${bruBin}`);
  }

  const commit = verifyBrunoCommit(brunoRoot);
  const cases = walkCases(casesDir);
  if (cases.length === 0) {
    throw new Error(`No .bru cases found in ${casesDir}`);
  }

  const primaryPort = Number.parseInt(process.env.WIRE_PORT || '18081', 10);
  const otherPort = Number.parseInt(process.env.WIRE_OTHER_PORT || '18082', 10);
  const servers = await startCaptureServers({ primaryPort, otherPort });

  fs.mkdirSync(outDir, { recursive: true });
  const manifest = {
    commit,
    node: process.version,
    recordedAt: new Date().toISOString(),
    total: cases.length,
    recorded: 0,
    failed: []
  };

  try {
    for (const relBru of cases) {
      const caseName = relBru.slice(0, -4);
      servers.clear();
      const res = await runBruCase(bruBin, casesDir, relBru, servers.primaryPort, servers.otherPort);
      const rawHops = servers.take();
      if (rawHops.length === 0) {
        manifest.failed.push({
          case: caseName,
          reason: `no hops captured (exit=${res.code} signal=${res.signal})`,
          stderr: res.stderr.trim().slice(0, 400)
        });
        console.error(`FAIL ${caseName}: no hops captured (exit=${res.code})`);
        continue;
      }

      const normalizedHops = rawHops.map((raw) => normalizePorts(raw, servers.primaryPort, servers.otherPort));
      const outPath = path.join(outDir, `${caseName}.wire`);
      fs.mkdirSync(path.dirname(outPath), { recursive: true });
      fs.writeFileSync(outPath, encodeGolden(caseName, normalizedHops));
      manifest.recorded += 1;

      const warn = res.code !== 0 ? ` (cli exit=${res.code})` : '';
      console.log(`OK   ${caseName}: ${normalizedHops.length} hop(s)${warn}`);
    }
  } finally {
    await servers.close();
  }

  fs.writeFileSync(path.join(outDir, 'manifest.json'), JSON.stringify(manifest, null, 2) + '\n');
  console.log(`\nRecorded ${manifest.recorded}/${manifest.total} cases into ${outDir}`);
  if (manifest.failed.length > 0) {
    console.error(`Failed ${manifest.failed.length} case(s):`, manifest.failed.map((f) => f.case).join(', '));
    process.exitCode = 1;
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
