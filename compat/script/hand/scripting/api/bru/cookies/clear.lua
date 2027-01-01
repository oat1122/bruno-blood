-- Clear the whole jar with and without a callback.
local host = "https://testbench-sanity.usebruno.com"
function pre_request()
  bru.cookies.jar().setCookies(host,{
    {key="test_cookie_1",value="value1",path="/",secure=true},
    {key="test_cookie_2",value="value2",path="/",secure=true}
  })
  print("Test cookies set up for clear test")
end
function post_response()
  local jar = bru.cookies.jar()
  local before = jar.getCookies(host)
  print("Found " .. #before .. " cookies before clearing")
  test("cookies should exist before clearing", function()
    expect(before).to.be.an("array")
    expect(#before).to.be.greaterThan(0)
  end)
  jar.clear()
  print("Cookie jar cleared")
end
function tests()
  local jar = bru.cookies.jar()
  test("should have no cookies after clearing", function()
    local after = jar.getCookies(host)
    expect(after).to.be.an("array")
    expect(#after).to.equal(0)
  end)
  jar.clear(function(err)
  test("should successfully clear with callback", function() expect(err).to.be.Nil() end)
  end)
end
