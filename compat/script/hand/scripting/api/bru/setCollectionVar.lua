-- Read back a post-response collection write.
function post_response() bru.setCollectionVar("testSetCollectionVar","collection-test-value") end
function tests()
  test("should set collection var in scripts", function() expect(bru.getCollectionVar("testSetCollectionVar")).to.equal("collection-test-value") end)
end
