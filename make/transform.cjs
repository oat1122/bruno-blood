'use strict';
const { createRequire } = require('node:module');
const path = require('node:path');
const req = createRequire(path.join(process.cwd(), 'package.json'));
const babel = req('babel-jest').createTransformer();
const { parse, traverse } = req('@babel/core');

function instrument(code) {
  const ast = parse(code, { configFile: false, babelrc: false, sourceType: 'unambiguous' });
  const edits = [];
  traverse(ast, {
    CallExpression({ node }) {
      const target = node.arguments[0]?.value;
      if (node.callee.name !== 'require' || typeof target !== 'string') return;
      if (!/^\.\/(?!helpers|compare-)|^(?:\.\.\/)+(?:bruno-converters\/)?(?:src\/|dist\/esm)/.test(target)) return;
      edits.push({ start: node.start, end: node.end, target });
    }
  });
  for (const { start, end, target } of edits.reverse()) {
    code = code.slice(0, start) + 'globalThis.g0Observe(' + JSON.stringify(target) +
      ', ' + code.slice(start, end) + ')' + code.slice(end);
  }
  return code;
}

module.exports = {
  process(text, file, options) {
    const result = process.env.G0_PACKAGE === 'electron' ? { code: text } : babel.process(text, file, options);
    if (/\.(test|spec)\.js$/.test(file) && !file.includes('/node_modules/')) {
      result.code = instrument(result.code);
    }
    return result;
  }
};
