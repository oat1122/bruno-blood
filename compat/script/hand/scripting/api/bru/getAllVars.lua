-- Check runtime values and isolation of the returned copy.
function pre_request()
  bru.setVar("testGetAllVarsA","alphaValue")
  bru.setVar("testGetAllVarsB","betaValue")
end
function tests()
  test("should return all runtime vars", function()
    local v = bru.getAllVars()
    expect(v.testGetAllVarsA).to.equal("alphaValue")
    expect(v.testGetAllVarsB).to.equal("betaValue")
  end)
  test("should return a shallow copy", function()
    local v = bru.getAllVars()
    v.testGetAllVarsA = "mutated"
    expect(bru.getAllVars().testGetAllVarsA).to.equal("alphaValue")
  end)
end
