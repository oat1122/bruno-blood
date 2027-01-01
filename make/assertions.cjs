'use strict';
const assert = require('node:assert/strict');
const { pkg, fromRoot, json } = require('./corpus.cjs');
const { AssertRuntime } = fromRoot('@usebruno/js');
const { loader } = require(pkg('js/src/sandbox/quickjs'));

const operands = {
  eq: '1', neq: '1', gt: '1', gte: '1', lt: '1', lte: '1',
  in: '[0,1,"ab"]', notIn: '[0,1,"ab"]', contains: 'a', notContains: 'a',
  length: '2', matches: '/^a/', notMatches: '/^a/', startsWith: 'a', endsWith: 'b',
  between: '0,2', isEmpty: '', isNotEmpty: '', isNull: '', isUndefined: '',
  isDefined: '', isTruthy: '', isFalsy: '', isJson: '', isNumber: '', isString: '',
  isBoolean: '', isArray: ''
};
const expressions = [
  'undefined', 'null', 'false', 'true', '-1', '0', '1', '2', '3', '1.5',
  '""', '"0"', '"1"', '"ab"', '"🙂"', '[]', '["a","b"]', '({})', '({a:1})',
  '"9007199254740993"', 'res.status', 'res.body.missing'
];

module.exports = async function assertions() {
  await loader();
  const values = Object.entries(operands).map(([op, arg]) => (op + ' ' + arg).trim());
  values.push('', 'ab', 'unknown text', 'eq "1"', 'eq true', 'eq false', 'eq null',
    'eq undefined', 'eq 9007199254740993', 'isDefined ignored', 'eq {{one}}',
    'eq $' + '{1+1}', 'in 0,1', 'matches /[/', 'between 1,1');
  const result = {};
  for (const runtime of ['nodevm', 'quickjs']) {
    const runner = new AssertRuntime({ runtime });
    const response = { status: 200, statusText: 'OK', data: {}, headers: {}, responseTime: 1 };
    const request = { method: 'GET', url: 'http://127.0.0.1/', headers: {} };
    const tests = expressions.flatMap(name => values.map(value => ({ name, value, enabled: true })));
    tests.push({ name: 'disabled', value: 'eq 1', enabled: false });
    const rows = runner.runAssertions(tests, request, response, { one: '1' }, {}, {});
    assert.equal(rows.length, expressions.length * values.length);
    assert.deepEqual(new Set(rows.map(r => r.operator)), new Set(Object.keys(operands)));
    for (const op of Object.keys(operands)) {
      assert(rows.some(r => r.operator === op && r.status === 'pass'), runtime + ' never passed ' + op);
    }
    json('assertions/' + runtime + '.json', { expressions, values, response, env: { one: '1' }, rows });
    result[runtime] = rows.length;
  }
  return result;
};
