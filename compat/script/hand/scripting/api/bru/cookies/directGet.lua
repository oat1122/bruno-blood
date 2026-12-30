-- Look up session cookies by name and value.
function pre_request()
  bru.cookies.jar().setCookie(bru.getEnvVar("localhost"),{key="session",value="abc123",path="/"})
end
function tests()
  local c = bru.cookies
  test("get() should return value for existing cookie", function() expect(c.get("session")).to.equal("abc123") end)
  test("get() should return undefined for nonexistent cookie", function() expect(c.get("nonexistent")).to.be.Undefined() end)
  test("has() should return true for existing cookie", function() expect(c.has("session")).to.be.True() end)
  test("has() should return false for nonexistent cookie", function() expect(c.has("nonexistent")).to.be.False() end)
  test("has() with value should return true when value matches", function() expect(c.has("session","abc123")).to.be.True() end)
  test("has() with value should return false when value does not match", function() expect(c.has("session","wrong")).to.be.False() end)
  c.jar().clear()
end
