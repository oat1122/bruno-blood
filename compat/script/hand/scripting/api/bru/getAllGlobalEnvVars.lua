-- Check global values and isolation of the returned copy.
function pre_request()
  bru.setGlobalEnvVar("testGlobalA","valueA")
  bru.setGlobalEnvVar("testGlobalB","valueB")
end
function tests()
  test("should return all global env vars", function()
    local v = bru.getAllGlobalEnvVars()
    expect(v.testGlobalA).to.equal("valueA")
    expect(v.testGlobalB).to.equal("valueB")
  end)
  test("should return a shallow copy", function()
    local v = bru.getAllGlobalEnvVars()
    v.testGlobalA = "mutated"
    expect(bru.getAllGlobalEnvVars().testGlobalA).to.equal("valueA")
  end)
end
