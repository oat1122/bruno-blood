-- Delete a collection variable across phases and retry with an unknown key.
function pre_request() bru.setCollectionVar("testDeleteCollectionVar","to-be-deleted") end
function post_response() bru.deleteCollectionVar("testDeleteCollectionVar") end
function tests()
  test("should delete collection var", function() expect(bru.getCollectionVar("testDeleteCollectionVar")).to.be.Undefined() end)
  test("should not throw when deleting non-existent key", function()
    expect(function() bru.deleteCollectionVar("non-existent-key") end).to.Not.throw()
  end)
end
