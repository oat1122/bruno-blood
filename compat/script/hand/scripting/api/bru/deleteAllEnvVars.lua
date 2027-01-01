-- Clear environment variables twice, preserve the name and restore values.
function pre_request()
  bru.setEnvVar("testDelAllEnvVar","to-be-deleted")
end

function tests()
  local saved = bru.getAllEnvVars()
  bru.deleteAllEnvVars()
  test("should delete all env vars", function() expect(bru.getEnvVar("testDelAllEnvVar")).to.be.Undefined() end)
  test("should preserve env name after deleting all vars", function() expect(bru.getEnvName()).to.equal("Prod") end)
  test("should not throw when called on empty scope", function() expect(bru.deleteAllEnvVars).to.Not.throw() end)
  for k,v in pairs(saved) do bru.setEnvVar(k,v) end
end
