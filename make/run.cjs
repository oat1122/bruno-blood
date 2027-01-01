'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { execFileSync } = require('node:child_process');
const assert = require('node:assert/strict');

const commit = '820a6da8d5fb4456e1c7e4a547fbc0342f8bfb8f';
const archive = path.resolve(process.argv[2]);
const output = path.resolve(process.argv[3]);
const root = path.resolve('bruno');
assert.equal(process.versions.node.split('.')[0], '24', 'Node 24 required');
for (const file of fs.readdirSync(__dirname).filter(f => f.endsWith('.cjs'))) {
  execFileSync(process.execPath, ['--check', path.join(__dirname, file)], { stdio: 'inherit' });
}
const head = Buffer.alloc(1024);
const fd = fs.openSync(archive, 'r');
fs.readSync(fd, head, 0, head.length, 0);
fs.closeSync(fd);
assert(head.includes('comment=' + commit + '\n'), 'Expected uncompressed git archive of ' + commit);
assert(!fs.existsSync(output), 'Choose a fresh output directory');
assert(!fs.existsSync(path.join(root, 'package.json')), 'Use a fresh bruno/ dependency tree');
assert(fs.existsSync(path.join(root, 'node_modules/jest/bin/jest.js')),
  'Missing offline Linux workspace dependencies under bruno/ (git archive excludes them)');
fs.mkdirSync(output);
const scratch = fs.mkdtempSync(path.resolve('g0-work-'));
const env = {
  PATH: process.env.PATH, HOME: scratch, TMPDIR: scratch, LANG: 'C.UTF-8', TZ: 'UTC',
  G0_ROOT: root, G0_OUT: output, G0_TMP: scratch, G0_SHA: commit,
  ELECTRON_OVERRIDE_DIST_PATH: scratch, npm_config_offline: 'true', npm_config_audit: 'false', npm_config_update_notifier: 'false',
  npm_config_ignore_scripts: 'true', NO_PROXY: '*', CI: 'true'
};
const run = (cmd, args) => execFileSync(cmd, args, { env, cwd: root, stdio: 'inherit' });
for (const dir of ['collection', 'additional-context-root-lib']) {
  assert(fs.existsSync(path.join(root, 'packages/bruno-tests', dir, 'node_modules')),
    'Missing offline test dependencies for ' + dir);
}
run('tar', ['-xf', archive]);
run('npm', ['run', 'generate', '--workspace=packages/bruno-sqlite']);
for (const target of ['graphql-docs', 'bruno-query', 'bruno-common', 'bruno-converters',
  'bruno-requests', 'schema-types', 'bruno-filestore', 'bruno-io', 'bruno-sqlite']) {
  run('npm', ['run', 'build:' + target]);
}
run('npm', ['run', 'sandbox:bundle-libraries', '--workspace=packages/bruno-js']);
assert(fs.existsSync(path.join(root, 'packages/bruno-js/src/sandbox/bundle-browser-rollup.js')));
run(process.execPath, [path.join(__dirname, 'generate.cjs')]);
