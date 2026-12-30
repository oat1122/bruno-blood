-- Delete a global variable across phases and retry with an unknown key.
function pre_request() bru.setGlobalEnvVar("testDeleteGlobalEnvVar","to-be-deleted") end
function post_response() bru.deleteGlobalEnvVar("testDeleteGlobalEnvVar") end
function tests()
  test("should delete global env var", function() expect(bru.getGlobalEnvVar("testDeleteGlobalEnvVar")).to.be.Undefined() end)
  test("should not throw when deleting non-existent key", function()
    expect(function() bru.deleteGlobalEnvVar("non-existent-key") end).to.Not.throw()
  end)
end
