-- Check that host is present and the reserved name absent.
function tests()
  test("should return all env vars including host", function() expect(bru.getAllEnvVars().host).to.be.a("string") end)
  test("should not include __name__ in result", function() expect(bru.getAllEnvVars().__name__).to.be.Undefined() end)
end
