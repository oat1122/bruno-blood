-- Test membership directly and through a callback.
local host = "https://testbench-sanity.usebruno.com"
function pre_request() bru.cookies.jar().setCookie(host,"existing_cookie","some_value") end
function tests()
  local jar = bru.cookies.jar()
  test("should return true for a cookie that exists", function() expect(jar.hasCookie(host,"existing_cookie")).to.be.True() end)
  test("should return false for a cookie that does not exist", function() expect(jar.hasCookie(host,"nonexistent_cookie")).to.be.False() end)
  jar.hasCookie(host,"existing_cookie",function(err,found)
  test("should work with callback pattern", function()
    expect(err).to.be.Nil()
    expect(found).to.be.True()
  end)
  end)
  jar.clear()
end
