-- Read back a post-response environment write.
function post_response() bru.setEnvVar("testSetEnvVar","bruno-29653") end
function tests()
  test("should set env var in scripts", function() expect(bru.getEnvVar("testSetEnvVar")).to.equal("bruno-29653") end)
end
