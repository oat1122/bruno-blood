-- Read back and overwrite a global.
function post_response() bru.setGlobalEnvVar("testSetGlobalEnvVar","global-test-value") end
function tests()
  test("should set global env var in scripts", function() expect(bru.getGlobalEnvVar("testSetGlobalEnvVar")).to.equal("global-test-value") end)
  test("should overwrite existing global env var", function()
    bru.setGlobalEnvVar("testSetGlobalEnvVar","overwritten")
    expect(bru.getGlobalEnvVar("testSetGlobalEnvVar")).to.equal("overwritten")
  end)
end
