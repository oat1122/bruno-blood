-- Distinguish a known key from a missing one.
function tests()
  test("should return true for existing collection var", function() expect(bru.hasCollectionVar("collection-var")).to.be.True() end)
  test("should return false for nonexistent collection var", function() expect(bru.hasCollectionVar("nonexistent-collection-var")).to.be.False() end)
end
