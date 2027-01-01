-- Retrieve a named cookie and verify its fields in the callback.
local host = "https://testbench-sanity.usebruno.com"
function pre_request() bru.cookies.jar().setCookie(host,"name","value") end
function tests()
  local jar = bru.cookies.jar()
  jar.getCookie(host,"name",function(err,c)
    if err then error(err.message) end
  test("should successfully retrieve cookie data", function()
    expect(c).to.have.property("key")
    expect(c).to.have.property("value")
    expect(c.key).to.equal("name")
    expect(c.value).to.be.a("string")
    expect(c.value).to.Not.be.empty()
    expect(c.domain).to.include("usebruno.com")
    print("Retrieved cookie:",c)
  end)
  end)
  jar.clear()
end
