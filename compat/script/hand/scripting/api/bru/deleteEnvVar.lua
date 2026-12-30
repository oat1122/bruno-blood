-- Delete an environment variable across phases and retry with an unknown key.
function pre_request() bru.setEnvVar("testDeleteEnvVar","to-be-deleted") end
function post_response() bru.deleteEnvVar("testDeleteEnvVar") end
function tests()
  test("should delete env var", function() expect(bru.getEnvVar("testDeleteEnvVar")).to.be.Undefined() end)
  test("should not throw when deleting non-existent key", function()
    expect(function() bru.deleteEnvVar("non-existent-key") end).to.Not.throw()
  end)
end
