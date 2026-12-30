-- Read the synthetic process variable.
function tests()
  test("bru.getProcessEnv()", function() expect(bru.getProcessEnv("PROC_ENV_VAR")).to.equal("woof") end)
end
