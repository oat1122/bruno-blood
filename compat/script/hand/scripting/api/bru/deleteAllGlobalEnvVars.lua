-- Clear global variables twice and restore them.
function pre_request()
  bru.setGlobalEnvVar("testDelAllGlobalA","a")
  bru.setGlobalEnvVar("testDelAllGlobalB","b")
end

function tests()
  local saved = bru.getAllGlobalEnvVars()
  bru.deleteAllGlobalEnvVars()
  test("should delete all global env vars", function()
    expect(bru.getGlobalEnvVar("testDelAllGlobalA")).to.be.Undefined()
    expect(bru.getGlobalEnvVar("testDelAllGlobalB")).to.be.Undefined()
  end)
  test("should not throw when called on empty scope", function() expect(bru.deleteAllGlobalEnvVars).to.Not.throw() end)
  for k,v in pairs(saved) do bru.setGlobalEnvVar(k,v) end
end
