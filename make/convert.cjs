'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { tmp, clean, json, errorOf, fromRoot } = require('./corpus.cjs');
const converters = fromRoot('@usebruno/converters');
const yaml = fromRoot('js-yaml');

function select(file) {
  if (file.startsWith('packages/bruno-converters/tests/') && file.endsWith('.json')) return 'postmanToBruno';
  if (!file.startsWith('e2e/tests/') || !/\.(json|ya?ml|wsdl|xml|txt)$/.test(file)) return;
  if (!/\/(fixtures|test-data)\//.test(file) || /\/(collections?|init-user-data)\/|\/bruno\.json$/.test(file)) return;
  if (/\/import-environment\//.test(file)) {
    if (file.endsWith('.json')) return file.includes('postman-env') ? 'postmanToBrunoEnvironment' : 'app';
    return;
  }
  if (!/\/(import|openapi-sync|open-collection-modal)\//.test(file)) return;
  if (/\.wsdl$|\.xml$/.test(file)) return 'wsdlToBruno';
  if (/openapi|swagger/i.test(file)) return 'openApiToBruno';
  if (/insomnia/i.test(file)) return 'insomniaToBruno';
  if (/postman/i.test(file)) return 'postmanToBruno';
  if (/\.ya?ml$/.test(file)) return 'openCollectionToBruno';
  return 'app';
}

function wsdlOptions(file, references) {
  const dir = path.dirname(file) + '/';
  return {
    uri: file,
    async resolve(base, ref) {
      const uri = path.normalize(path.join(path.dirname(base), ref));
      assert(uri.startsWith(dir) && /\.xsd$/.test(uri), 'Expected local WSDL schema');
      const text = clean(uri);
      references[uri] = text;
      return { text, uri };
    }
  };
}

async function pair(file, converter) {
  const input = clean(file);
  const record = { file, converter, input };
  const convert = converters[converter];
  assert.equal(typeof convert, 'function', converter);
  try {
    if (converter === 'wsdlToBruno') {
      record.references = {};
      record.expected = await convert(input, wsdlOptions(file, record.references));
    } else {
      const data = /\.json$/.test(file) ? JSON.parse(input) : yaml.load(input);
      record.expected = await convert(data);
    }
    if (file.includes('/round-trip/fixtures/')) {
      const original = structuredClone(record.expected.collection);
      record.brunoToPostman = await converters.brunoToPostman(original);
    }
    if (converter === 'openCollectionToBruno') {
      record.brunoToOpenCollection = converters.brunoToOpenCollection(structuredClone(record.expected));
    }
  } catch (e) {
    if (e.code === 'MODULE_NOT_FOUND' || e instanceof ReferenceError) throw e;
    record.error = errorOf(e);
  }
  json('convert/files/' + file + '.json', record);
  return { file, converter, error: record.error };
}

module.exports = async function convert(paths) {
  const entries = [];
  const app = [];
  for (const file of paths) {
    const converter = select(file);
    if (!converter) continue;
    if (converter === 'app') app.push(file);
    else entries.push(await pair(file, converter));
  }
  fs.writeFileSync(path.join(tmp, 'app.json'), JSON.stringify(app));
  json('convert/index.json', { entries, app });
  const roundTrip = entries.filter(r => r.file.includes('/round-trip/fixtures/'));
  assert.equal(roundTrip.length, 13);
  assert(!roundTrip.some(r => r.error), 'Postman round trip failed');
  for (const converter of new Set(entries.map(r => r.converter))) {
    assert(entries.some(r => r.converter === converter && !r.error), 'No successful ' + converter);
  }
  return { files: entries.length, app: app.length, errors: entries.filter(r => r.error).length };
};
