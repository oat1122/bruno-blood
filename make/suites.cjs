'use strict';
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const { root, tmp, out, pkg, json } = require('./corpus.cjs');

const patterns = {
  converters: /^tests\/.*\.(spec|test)\.js$/,
  app: /^src\/utils\/(curl|importers|exporters)\/.*\.spec\.js$/,
  electron: /^tests\/ipc\/(openapi-sync-.*\.spec|wsdl\.test)\.js$/
};

function run(name, paths) {
  const cwd = pkg(name);
  const inputs = paths.filter(p => patterns[name].test(path.relative(cwd, path.join(root, p))));
  const config = name === 'electron' ? require(path.join(cwd, 'package.json')).jest :
    require(path.join(cwd, 'jest.config.js'));
  config.rootDir = cwd;
  config.setupFilesAfterEnv = [...(config.setupFilesAfterEnv || []), path.join(__dirname, 'observe.cjs')];
  config.transform = { '^.+\\.[jt]sx?$': path.join(__dirname, 'transform.cjs') };
  const report = path.join(tmp, 'report-' + name + '.json');
  const args = [path.join(root, 'node_modules/jest/bin/jest.js'), '--runInBand', '--no-cache',
    '--silent', '--json', '--outputFile', report, '--config', JSON.stringify(config),
    '--runTestsByPath', ...inputs.map(file => path.join(root, file))];
  if (name === 'electron') args.unshift('--experimental-vm-modules');
  const child = spawnSync(process.execPath, args, {
    cwd, env: { ...process.env, G0_PACKAGE: name }, stdio: ['ignore', 'ignore', 'pipe'],
    maxBuffer: 32 << 20, timeout: 900000
  });
  if (child.error) throw child.error;
  if (!fs.existsSync(report)) throw Error('No Jest report for ' + name + ' (exit ' + child.status + ')');
  const result = JSON.parse(fs.readFileSync(report, 'utf8'));
  const suites = result.testResults.map(s => {
    const file = path.relative(root, s.name);
    const dest = path.join(out, 'convert/spec', file + '.jsonl');
    let pairs = 0;
    if (fs.existsSync(dest)) {
      for (const line of fs.readFileSync(dest, 'utf8').trim().split('\n')) {
        const record = JSON.parse(line);
        assert('input' in record && ('expected' in record || 'error' in record));
        pairs++;
      }
    }
    return { file, status: s.status, pairs, tests: s.assertionResults.length,
      pending: s.assertionResults.filter(t => t.status === 'pending').map(t => t.fullName),
      failures: s.assertionResults.filter(t => t.status === 'failed').map(t => t.fullName),
      diagnostic: s.status === 'failed' ? s.message?.split('\n').slice(0, 5) : undefined };
  });
  const summary = { name, exit: child.status, expectedFiles: inputs.length, files: suites.length,
    tests: result.numTotalTests, passed: result.numPassedTests, pending: result.numPendingTests,
    failed: result.numFailedTests, withoutPairs: suites.filter(s => s.pairs === 0).map(s => s.file),
    pairs: suites.reduce((n, s) => n + s.pairs, 0) };
  json('convert/' + name + '.json', { summary, suites });
  return summary;
}

module.exports = function suites(paths) {
  const reports = Object.keys(patterns).map(name => run(name, paths));
  console.log(JSON.stringify(reports));
  assert.equal(reports[0].expectedFiles, 107);
  for (const r of reports) {
    assert.equal(r.files, r.expectedFiles, r.name);
    assert.equal(r.exit, 0, r.name + ' failed, inspect convert/' + r.name + '.json');
    assert(r.pairs > 0, 'Missing converter calls for ' + r.name);
  }
  const app = JSON.parse(fs.readFileSync(path.join(tmp, 'app.json'), 'utf8'));
  for (const file of app) assert(fs.existsSync(path.join(out, 'convert/files', file + '.json')), file);
  return reports;
};
