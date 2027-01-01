'use strict';
const path = require('node:path');
const { pkg, fromRoot } = require('./corpus.cjs');
const { getOptions } = require(pkg('cli/src/utils/bru'));
const { runSingleRequest } = require(pkg('cli/src/runner/run-single-request'));
const { findItemInCollection } = require(pkg('cli/src/utils/collection'));
const { cloneDeep } = fromRoot('lodash');
Object.assign(getOptions(), { noproxy: true });

function executor(collection, { runtime = 'nodevm', env = {}, vars = {}, globals = {} } = {}) {
  const folder = collection.pathname;
  const execute = async item => runSingleRequest(cloneDeep(item), folder, vars, env,
    { PROC_ENV_VAR: 'woof' }, collection.brunoConfig, collection.root, runtime,
    collection, byName, globals);
  async function byName(name) {
    const suffix = '.' + collection.format;
    const file = path.join(folder, name.endsWith(suffix) ? name : name + suffix);
    const item = findItemInCollection(collection, file);
    if (!item) throw Error('Unknown request ' + name);
    return (await execute(item)).response;
  }
  return execute;
}

function summary(result) {
  const { status, error, response, nextRequestName, shouldStopRunnerExecution } = result;
  const record = { status, error, httpStatus: response?.status, nextRequestName, shouldStopRunnerExecution };
  for (const phase of ['assertionResults', 'preRequestTestResults', 'postResponseTestResults', 'testResults']) {
    record[phase] = (result[phase] || []).map(({ stack, ...rest }) => rest);
  }
  return record;
}

function synthetic(name, request, folder) {
  const item = {
    name, type: 'http-request', pathname: path.join(folder, name + '.bru'),
    settings: { encodeUrl: true, followRedirects: true, timeout: 10000 },
    request: { method: 'GET', headers: [], params: [], vars: {}, auth: { mode: 'none' },
      body: { mode: 'none' }, script: {}, ...request }
  };
  return { pathname: folder, brunoConfig: { name: 'G0', scripts: {} }, root: {}, items: [item] };
}

module.exports = { executor, summary, synthetic };
