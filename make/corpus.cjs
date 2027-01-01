'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { createRequire } = require('node:module');
const { G0_ROOT: root, G0_OUT: out, G0_TMP: tmp } = process.env;
const fromRoot = createRequire(path.join(root, 'package.json'));
const pkg = name => path.join(root, 'packages/bruno-' + name);
const source = file => fs.readFileSync(path.join(root, file), 'utf8');

function* files(dir) {
  for (const name of fs.readdirSync(path.join(root, dir)).sort()) {
    const file = path.join(dir, name);
    const stat = fs.lstatSync(path.join(root, file));
    if (stat.isFile()) yield file;
    if (stat.isDirectory() && !['node_modules', 'dist', 'coverage', '.git'].includes(name)) {
      yield* files(file);
    }
  }
}

function save(file, data) {
  const destination = path.join(out, file);
  fs.mkdirSync(path.dirname(destination), { recursive: true });
  fs.writeFileSync(destination, data, { flag: 'wx' });
}

const rules = [
  ['PEM', /-----BEGIN [A-Z ]*PRIVATE KEY-----[\s\S]*?-----END [A-Z ]*PRIVATE KEY-----/g, 'G0-FAKE-PEM'],
  ['JWT', /\beyJ[\w-]{6,}(?:\.[\w-]*){0,2}/g, 'g0.fake.token'],
  ['provider key', /\b(?:gh[pousr]_|github_pat_|AKIA|ASIA|sk-|AIza|glpat-|xox[baprs]-|PMAK-|ya29\.)[\w.-]{8,}/gi, 'G0-FAKE-KEY'],
  ['email', /[\w.+-]+@[\w.-]+\.[a-z]{2,}/gi, 'fixture@example.invalid'],
  ['user path', /\/(?:Users|home)\/[\w.-]+\//g, '/home/fixture/'],
  ['Postman link', /https?:\/\/(?:go\.)?postman\.co\/[^\s"'\\]+/gi, 'https://example.invalid/collection'],
  ['exporter', /("_exporter_id"\s*:\s*")\d+/g, '$1G0-FAKE'],
  ['Postman credential', /("(?:key|name)"\s*:\s*"[\w.-]*(?:token|key|secret|password|authorization)"\s*,\s*"value"\s*:\s*")[\w.+/=-]{10,}/gi, '$1G0-FAKE'],
  ['environment credential', /(\bname:\s*[\w.-]*(?:token|key|secret|password|authorization)["']?\s+value:\s*["']?)[\w.+/=-]{10,}/gi, '$1G0-FAKE'],
  ['EdgeGrid token', /\bakaa-[a-z0-9-]{15,}/gi, 'G0-FAKE-EDGEGRID'],
  ['certificate', /-----BEGIN CERTIFICATE-----[\s\S]*?-----END CERTIFICATE-----/g, 'G0-FAKE-CERT'],
  ['bearer', /(\bBearer[ \t]+)[a-z0-9._~+/=-]{12,}/gi, '$1G0-FAKE'],
  ['credential', /((?:password|signature|consumer[-_]?key|secret|api[-_]?key|access[-_]?key(?:id)?|access[-_]?token|refresh[-_]?token|client[-_]?id|private[-_]?key|token)["']?\s*[:=]\s*["']?)[a-z0-9_.+/=-]{10,}/gi, '$1G0-FAKE']
];

function redact(file, text) {
  for (const [kind, pattern, replacement] of rules) {
    const matches = text.match(pattern);
    if (!matches) continue;
    const next = text.replace(pattern, replacement);
    if (next !== text) {
      const record = { file, kind, count: matches.length, replacement };
      fs.appendFileSync(path.join(out, 'replacements.jsonl'), JSON.stringify(record) + '\n');
      text = next;
    }
  }
  if (/-----BEGIN [A-Z ]*PRIVATE KEY/.test(text)) throw Error('Unclosed key in ' + file);
  return text;
}

function clean(file) {
  return redact(file, source(file));
}

function json(file, value) {
  const text = JSON.stringify(value, (k, v) => k === 'uid' ? undefined : v, 2);
  const safe = redact(file, text);
  JSON.parse(safe);
  save(file, safe + '\n');
}

function errorOf(error) {
  return { name: error?.name || 'Error', message: String(error?.message ?? error).replaceAll(root, '<root>') };
}

module.exports = { root, out, tmp, pkg, fromRoot, source, files, clean, redact, save, json, errorOf };
