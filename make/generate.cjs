'use strict';
const { files, source, save, json, redact } = require('./corpus.cjs');
const { restrictNetwork, withListener } = require('./loopback.cjs');
const log = console.log.bind(console);
const reports = { commit: process.env.G0_SHA, node: process.version };
const errors = [];

async function stage(name, fn) {
  log('G0 ' + name);
  try {
    reports[name] = await fn();
  } catch (error) {
    const diagnostic = redact(name, String(error?.stack || error));
    errors.push({ name, diagnostic });
    log(diagnostic);
  }
}

async function main() {
  restrictNetwork();
  const paths = [...files('e2e/tests'), ...files('packages')];
  save('license.md', source('license.md'));
  save('replacements.jsonl', '');
  console.log = console.warn = console.error = console.info = console.debug = () => {};
  await stage('formats', () => require('./formats.cjs')(paths));
  await stage('convert', () => require('./convert.cjs')(paths));
  await stage('assertions', () => require('./assertions.cjs')());
  await stage('listener', async () => {
    await withListener(async listener => {
      await stage('wire', () => require('./wire.cjs')(listener));
      listener.take();
      await stage('probes', () => require('./scripts.cjs').runProbes(listener));
      listener.take();
      await stage('scripts', () => require('./scripts.cjs').scripts(listener));
    });
    return 'closed';
  });
  await stage('suites', () => require('./suites.cjs')(paths));
  json('manifest.json', { ...reports, errors });
  log(JSON.stringify({ ...reports, failedStages: errors.map(e => e.name) }));
  if (errors.length) process.exitCode = 1;
}
main().catch(error => {
  log(redact('fatal', String(error.stack)));
  process.exitCode = 1;
});
