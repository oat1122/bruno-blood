-- Read a collection default.
function tests()
  test("should get collection var in scripts", function() expect(bru.getCollectionVar("collection-var")).to.equal("collection-var-value") end)
end
