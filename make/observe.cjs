'use strict';
const fs = jest.requireActual('node:fs');
const path = require('node:path');
const { redact } = require('./corpus.cjs');
const { restrictNetwork } = require('./loopback.cjs');
const file = path.relative(process.env.G0_ROOT, expect.getState().testPath);
const destination = path.join(process.env.G0_OUT, 'convert/spec', file + '.jsonl');
fs.mkdirSync(path.dirname(destination), { recursive: true });
const original = require('node:net').Socket.prototype.connect;
restrictNetwork();
afterAll(() => { require('node:net').Socket.prototype.connect = original; });

function snapshot(value) {
  const ancestors = [];
  return JSON.parse(JSON.stringify(value, function (key, v) {
    if (key === 'uid') return undefined;
    if (typeof v === 'undefined') return { $undefined: true };
    if (typeof v === 'function') return { $function: v.name };
    if (typeof v === 'bigint') return { $bigint: String(v) };
    if (typeof v === 'number' && !Number.isFinite(v)) return { $number: String(v) };
    if (v instanceof Error || Object.prototype.toString.call(v) === '[object Error]') {
      return { name: v.name, message: v.message };
    }
    if (!v || typeof v !== 'object') return v;
    while (ancestors.length && ancestors.at(-1) !== this) ancestors.pop();
    if (ancestors.includes(v)) return { $cycle: ancestors.indexOf(v) };
    ancestors.push(v);
    if (v instanceof Map) return { $map: [...v] };
    if (v instanceof Set) return { $set: [...v] };
    if (v instanceof RegExp) return { $regex: String(v) };
    return v;
  }));
}

let sequence = 0;
function wrap(target, name, fn) {
  if (typeof fn !== 'function' || jest.isMockFunction(fn)) return fn;
  return new Proxy(fn, {
    apply(original, receiver, args) {
      const record = { sequence: ++sequence, test: expect.getState().currentTestName,
        target, name, input: snapshot(args) };
      function emit(key, value) {
        record[key] = snapshot(value);
        const line = redact(file, JSON.stringify(record));
        JSON.parse(line);
        fs.appendFileSync(destination, line + '\n');
      }
      let result;
      try {
        result = Reflect.apply(original, receiver, args);
      } catch (e) {
        emit('error', e);
        throw e;
      }
      if (typeof result?.then === 'function') {
        result.then(v => emit('expected', v), e => emit('error', e));
      } else {
        emit('expected', result);
      }
      return result;
    }
  });
}

globalThis.g0Observe = (target, mod) => {
  if (typeof mod === 'function') return wrap(target, 'default', mod);
  if (!mod || typeof mod !== 'object') return mod;
  const descriptors = Object.getOwnPropertyDescriptors(mod);
  for (const [name, desc] of Object.entries(descriptors)) {
    if (name === '_test' && desc.value) desc.value = globalThis.g0Observe(target + '._test', desc.value);
    else if ('value' in desc) desc.value = wrap(target, name, desc.value);
    else if (desc.get) {
      const getter = desc.get;
      desc.get = () => wrap(target, name, getter.call(mod));
    }
  }
  return Object.create(Object.getPrototypeOf(mod), descriptors);
};

if (file.endsWith('/importers/bruno-environment.spec.js')) {
  const { clean, json, errorOf } = require('./corpus.cjs');
  const importer = name => require(path.join(process.env.G0_ROOT, 'packages/bruno-app/src/utils/importers', name));
  const inputs = JSON.parse(fs.readFileSync(path.join(process.env.G0_TMP, 'app.json'), 'utf8'));
  for (const inputFile of inputs) {
    test('G0 import ' + inputFile, async () => {
      const { processBrunoCollection } = importer('bruno-collection');
      const { processEnvironmentData } = importer('bruno-environment');
      const input = clean(inputFile);
      const env =inputFile.includes('/import-environment/');
      const record = { file: inputFile, input, converter: env ? 'processEnvironmentData' : 'processBrunoCollection' };
      try {
        const data = JSON.parse(input);
        record.expected = env ? processEnvironmentData(data, path.basename(inputFile), inputFile)
          : await processBrunoCollection(data);
      } catch (error) {
        record.error = errorOf(error);
      }
      json('convert/files/' + inputFile + '.json', record);
    });
  }
}
