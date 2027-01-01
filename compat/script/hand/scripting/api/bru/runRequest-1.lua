-- Check writes and response from runRequest-2.
function pre_request()
  bru.setVar("run-request-runtime-var",null)
  bru.setEnvVar("run-request-env-var",null)
  bru.setGlobalEnvVar("run-request-global-env-var",null)
  local r = bru.runRequest("scripting/api/bru/runRequest-2")
  bru.setVar("run-request-resp",{data=r.data,statusText=r.statusText,status=r.status})
end

function tests()
  test("should get runtime var set in runRequest-2", function()
    expect(bru.getVar("run-request-runtime-var")).to.equal("run-request-runtime-var-value")
  end)
  test("should get env var set in runRequest-2", function()
    expect(bru.getEnvVar("run-request-env-var")).to.equal("run-request-env-var-value")
  end)
  test("should get global env var set in runRequest-2", function()
    local value = bru.getGlobalEnvVar("run-request-global-env-var")
    if req.getExecutionMode() == "runner" then expect(value).to.equal("run-request-global-env-var-value") end
  end)
  test("should get response of runRequest-2", function()
    expect(json.encode(bru.getVar("run-request-resp"))).to.equal('{"data":"bruno","statusText":"OK","status":200}')
  end)
end
