'use strict';
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const { randomUUID } = require('node:crypto');
const normalized = require('./normalize.cjs');
const { tmp, save, json } = require('./corpus.cjs');
const { executor, synthetic, summary } = require('./execute.cjs');

function cases() {
  const field = (name, value) => ({ name, value, enabled: true, type: 'text' });
  const body = (mode, data) => ({ method: 'POST', body: { mode, [mode]: data } });
  const headers = [field('X-Mixed', 'first'), field('x-mixed', 'last'), field('X-Blank', ''),
    { ...field('X-Disabled', 'no'), enabled: false }];
  return {
    get: {}, head: { method: 'HEAD' }, empty: { method: 'POST' }, custom: { method: 'PURGE' },
    query: { url: '{{host}}/wire?q=a b&q=%2F&empty=&emoji=🐾' },
    headers: { headers },
    omit: {}, explicit: { headers: [field('User-Agent', 'G0')] },
    pre: { script: { req: 'req.setHeader("X-From-Script", bru.getEnvVar("name"));' } },
    patch: { ...body('json', '{"n":1}'), method: 'PATCH' },
    path: { url: '{{host}}/wire?tag={{name}}&n={{number}}' },
    scheme: { url: '127.0.0.1:8081/wire' },
    repeated: { headers: [field('X-Fixture', 'one'), field('X-Fixture', 'two')] },
    json: body('json', '{\n  // comment\n  "name": "{{name}}"\n}'),
    text: body('text', 'π\r\nline 2\n'), xml: body('xml', '<g0/>'),
    graphql: body('graphql', { query: 'query Q($n:Int){n}', variables: '{"n":{{number}}}' }),
    form: body('formUrlEncoded', [field('a', 'a + b'), field('a', 'π'), field('empty', '')]),
    multipart: body('multipartForm', [field('a', 'b'), { ...field('file', ['sample.bin']), type: 'file' }]),
    binary: body('file', [{ selected: true, filePath: 'sample.bin', contentType: 'application/octet-stream' }]),
    basic: { auth: { mode: 'basic', basic: { username: 'fixture', password: 'fake' } } },
    bearer: { auth: { mode: 'bearer', bearer: { token: 'fake' } } },
    key: { auth: { mode: 'apikey', apikey: { key: 'key', value: 'fake', placement: 'queryparams' } } },
    cookie: { headers: [field('Cookie', 'demo=1; demo2=2')] },
    dynamic: { headers: [field('Date', new Date().toUTCString()), field('X-Nonce', randomUUID()),
      field('X-UUID', randomUUID())] },
    redirect: { url: '{{host}}/api/redirect/3' },
    noRedirect: { url: '{{host}}/redirect-to-ping' },
    replay: { ...body('multipartForm', [field('text', 'replay')]),
      url: '{{host}}/api/redirect/multipart-redirect-source' }
  };
}

module.exports = async function wire({ base, take }) {
  const sample = Buffer.from([0, 255, 13, 10, 1, 2]);
  fs.writeFileSync(path.join(tmp, 'sample.bin'), sample);
  save('wire/sample.bin', sample);
  const env = { host: base, name: 'G0', number: '3' };
  const index = [];
  const failures = [];
  for (const [name, request] of Object.entries(cases())) {
    const collection = synthetic(name, { url: base + '/wire', ...request }, tmp);
    const item = collection.items[0];
    if (name === 'noRedirect') item.settings.followRedirects = false;
    if (['omit', 'explicit'].includes(name)) item.settings.omitHeaders = ['User-Agent', 'Accept-Encoding'];
    const result = await executor(collection, { env })(item);
    const hops = take();
    const files = hops.map((bytes, i) => {
      assert(bytes.includes('\r\n\r\n'), 'Missing header terminator for ' + name);
      const file = 'wire/' + name + '/' + i + '.bin';
      save(file, bytes);
      const comparable = normalized(bytes);
      save(file.replace('.bin', '.normalized.bin'), comparable);
      if (name === 'multipart') assert(comparable.includes('--<boundary>--'));
      if (name === 'dynamic') {
        for (const value of ['port', 'nonce', 'uuid', 'date']) assert(comparable.includes('<' + value + '>'));
      }
      return file;
    });
    json('wire/' + name + '/case.json', {
      request: item.request, settings: item.settings, env, files, result: summary(result)
    });
    const expectedHops = { redirect: 4, replay: 2 }[name] ?? 1;
    if (result.status !== 'pass' || hops.length !== expectedHops) failures.push(name);
    if (['binary', 'multipart'].includes(name) && !hops[0]?.includes(sample)) failures.push(name);
    if (name === 'pre' && !hops[0]?.toString('latin1').toLowerCase().includes('x-from-script: g0')) failures.push(name);
    index.push({ name, files });
  }
  json('wire/index.json', index);
  assert.deepEqual(failures, [], 'Invalid wire cases ' + failures.join(', '));
  return index.length;
};
