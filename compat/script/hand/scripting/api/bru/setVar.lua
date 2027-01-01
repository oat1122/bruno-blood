-- Read back a runtime write.
function post_response() bru.setVar("testSetVar","bruno-test-87267") end
function tests()
  test("should get var in scripts", function() expect(bru.getVar("testSetVar")).to.equal("bruno-test-87267") end)
end
