-- Check collection values and isolation of the returned copy.
function pre_request()
  bru.setCollectionVar("testCollectionA","valueA")
  bru.setCollectionVar("testCollectionB","valueB")
end
function tests()
  test("should return all collection vars", function()
    local v = bru.getAllCollectionVars()
    expect(v.testCollectionA).to.equal("valueA")
    expect(v.testCollectionB).to.equal("valueB")
  end)
  test("should return a shallow copy", function()
    local v = bru.getAllCollectionVars()
    v.testCollectionA = "mutated"
    expect(bru.getAllCollectionVars().testCollectionA).to.equal("valueA")
  end)
end
