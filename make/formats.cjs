'use strict';
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const { tmp, pkg, fromRoot, clean, json, errorOf } = require('./corpus.cjs');
const store = fromRoot('@usebruno/filestore');
const convert = fromRoot('@usebruno/converters');
const yaml = fromRoot('js-yaml');

function kindOf(file, input) {
  const name = path.basename(file);
  if (name === 'workspace.yml') return 'Workspace';
  if (file.includes('/mocks/')) return 'MockServer';
  if (name === 'env.bru' || path.basename(path.dirname(file)) === 'environments') return 'Environment';
  if (/^folder\.(bru|yml)$/.test(name)) return 'Folder';
  if (/^openapi:/.test(input)) return 'OpenAPI';
  if (/^opencollection:/.test(input) && /^items:/m.test(input)) return 'OpenCollection';
  if (['collection.bru', 'opencollection.yml'].includes(name) || /^opencollection:/.test(input)) return 'Collection';
  return 'Request';
}

async function parse({ kind, format, input }) {
  if (kind === 'Workspace') {
    const dir = fs.mkdtempSync(path.join(tmp, 'workspace-'));
    fs.writeFileSync(path.join(dir, 'workspace.yml'), input);
    const { readWorkspaceConfig } = require(pkg('electron/src/utils/workspace-config'));
    return readWorkspaceConfig(dir);
  }
  if (kind === 'OpenAPI') return convert.openApiToBruno(input);
  if (kind === 'OpenCollection') return convert.openCollectionToBruno(yaml.load(input));
  return store['parse' + kind](input, { format });
}

async function formats(paths) {
  const fixtures = paths.filter(p => /\.(bru|yml)$/.test(p) && !p.endsWith('/docker-compose.yml'));
  const index = [];
  const embeddedErrors = [];
  const counts = { bru: 0, yml: 0 };
  for (const file of fixtures) {
    const format = path.extname(file).slice(1);
    const input = clean(file);
    const kind = kindOf(file, input);
    const record = { file, kind, format, input };
    counts[format]++;
    try {
      record.expected = await parse(record);
      if (record.expected === undefined) record.expected = { $undefined: true };
      const examples = record.expected?.examples;
      if (Array.isArray(examples)) examples.forEach((example, index) => {
        if (example?.error) embeddedErrors.push({ file, index, error: String(example.error) });
      });
    } catch (e) {
      if (e.code === 'MODULE_NOT_FOUND' || e instanceof ReferenceError) throw e;
      record.error = errorOf(e);
    }
    json('formats/' + file + '.json', record);
    index.push({ file, kind, error: record.error });
  }
  const errors = index.filter(r => r.error);
  json('formats/index.json', { counts, errors, embeddedErrors, fixtures: index });
  assert.deepEqual(counts, { bru: 833, yml: 739 });
  for (const kind of ['Workspace', 'Environment', 'Request', 'Folder', 'Collection', 'MockServer']) {
    assert(index.some(r => r.kind === kind && !r.error), 'No successful read for ' + kind);
  }
  assert(errors.some(r => r.file.includes('invalid-file-indicator/')), 'Missing invalid fixture errors');
  return { ...counts, errors: errors.length, embeddedErrors: embeddedErrors.length };
}
module.exports = formats;
