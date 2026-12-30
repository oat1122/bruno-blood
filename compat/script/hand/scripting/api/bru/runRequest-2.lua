-- Set runtime, environment and global variables inside a nested request.
function pre_request()
  bru.setVar("run-request-runtime-var","run-request-runtime-var-value")
  bru.setEnvVar("run-request-env-var","run-request-env-var-value")
  bru.setGlobalEnvVar("run-request-global-env-var","run-request-global-env-var-value")
end
