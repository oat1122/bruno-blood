'use strict';
const assert = require('node:assert/strict');
const path = require('node:path');
const { pkg, root, tmp, clean, fromRoot, json } = require('./corpus.cjs');
const { executor, summary, synthetic } = require('./execute.cjs');
const { createCollectionJsonFromPathname, getAllRequestsInFolder } = require(pkg('cli/src/utils/collection'));
const { getEnvVars } = require(pkg('cli/src/utils/bru'));
const { parseEnvironment } = fromRoot('@usebruno/filestore');

const probes = {
  semantics: {
    script: {
      req: [
        'const a = [3, 5]; let total = 0;',
        'for (let i = 0; i < a.length; i++) { if (i === 1) continue; total += a[i]; }',
        'bru.setVar("values", [a[0], a[1], 0 ? 1 : 2, "" ? 1 : 2, typeof a[2], "x" + 3, total]);',
        'req.setHeader("X-Probe", "yes");'
      ].join('\n'),
      res: 'await Promise.resolve(); bru.setVar("received", res.getStatus());'
    },
    tests: [
      'test("values", () => expect(bru.getVar("values")).to.eql([3,5,2,2,"undefined","x3",3]));',
      'test("body", () => expect(res.getBody()).to.have.jsonBody("ok", true));',
      'test("schema", () => expect(res.getBody()).to.have.jsonSchema({type:"object",required:["ok"]}));',
      'test("header", () => expect(req.getHeader("X-Probe")).to.equal("yes"));'
    ].join('\n')
  },
  failures: {
    tests: [
      'bru.setVar("retained", 1);',
      'test("pass", () => expect(true).to.be.true);',
      'test("fail", () => expect(1).to.equal(2));',
      'throw new Error("probe after two tests");'
    ].join('\n')
  }
};

async function runProbes({ base, take }) {
  for (const runtime of ['nodevm', 'quickjs']) {
    for (const [name, input] of Object.entries(probes)) {
      const collection = synthetic(name, { ...input, url: base + '/wire' }, tmp);
      const vars = {};
      const result = summary(await executor(collection, { runtime, vars })(collection.items[0]));
      json('scripts/probes/' + runtime + '-' + name + '.json', { input, runtime, vars, result });
      assert.equal(take().length, 1, runtime + ' ' + name);
      if (name === 'semantics') {
        assert.equal(vars.received, 200);
        assert.equal(result.testResults.length, 4);
        assert(result.testResults.every(test => test.status === 'pass'), runtime + ' semantics');
      } else {
        assert.equal(vars.retained, 1);
        assert(result.testResults.some(test => test.status === 'fail'));
      }
    }
  }
  return 4;
}

async function environment(collection, base) {
  const { format, pathname } = collection;
  const name = pathname.endsWith('onfail-collection') ? 'Test' : /\/(safe-mode|collection)$/.test(pathname) ? 'Prod' : 'Local';
  const file = path.join(pathname, 'environments', name + '.' + format);
  const env = pathname.endsWith('_exec') ? {} : getEnvVars(await parseEnvironment(
    clean(path.relative(root, file)), { format }));
  return { ...env, __name__: name, host: base, localhost: 'http://localhost:8081',
    'echo-host': base + '/', httpfaker: base, bearer_auth_token: 'your_secret_token' };
}

function localize(item, base) {
  const url = item.request.url;
  if (/^https:\/\/echo\.usebruno\.com\/?$/.test(url)) item.request.url = base + '/';
  if (url === 'http://127.0.0.1:59999/nope') return true;
  if (url === 'https://www.example.com') item.request.url = base + '/ping';
  if (/^https?:\/\/(?!localhost:8081\/|127\.0\.0\.1:8081\/)/.test(item.request.url)) return false;
  return !/\/(send-request\/|setUrl\.bru$|axios-pre-req-script\.bru$)/.test(item.pathname);
}

async function runCollection(name, { base, take }) {
  const collection = createCollectionJsonFromPathname(pkg('tests/' + name));
  const runtime = name === 'safe-mode' ? 'quickjs' : 'nodevm';
  const env = await environment(collection, base);
  const vars = {};
  const globals = {};
  const execute = executor(collection, { runtime, env, vars, globals });
  const entries = [];
  for (const item of getAllRequestsInFolder(collection.items)) {
    const file = path.relative(pkg('tests'), item.pathname);
    const originalUrl = item.request.url;
    if (!localize(item, base)) {
      entries.push({ file, blocked: 'external endpoint or script call' });
      continue;
    }
    const result = summary(await execute(item));
    if (file.endsWith('/onFail.yml')) {
      result.afterFailure = { runtime: vars.var, environment: env.envVar, global: globals.globalEnvVar };
    }
    const hops = take().length;
    const failed = Object.values(result).some(group =>
      Array.isArray(group) && group.some(test => test.status === 'fail'));
    const outcome = failed ? 'fail' : result.status;
    entries.push({ file, outcome, hops });
    json('scripts/' + file + '.json', { file, runtime, originalUrl, url: item.request.url, outcome, result });
  }
  return entries;
}

async function scripts(listener) {
  const rows = [];
  for (const name of ['collection', 'yml-collection', 'safe-mode', 'sandwich_exec', 'sequential_exec', 'workspaces/onfail/onfail-collection']) {
    rows.push(...await runCollection(name, listener));
  }
  json('scripts/index.json', rows);
  assert.equal(rows.length, 239);
  assert(rows.some(r => r.file === 'collection/ping.bru' && r.outcome === 'pass'));
  assert(rows.some(r => r.file.endsWith('/onFail.yml') && r.outcome === 'error'));
  assert(!global.brunoSkippedFiles?.length);
  return { total: rows.length, blocked: rows.filter(r => r.blocked).length,
    failures: rows.filter(r => ['error', 'fail'].includes(r.outcome)).length };
}
module.exports = { scripts, runProbes };
