-- Delete one named cookie without deleting its neighbor.
local host = "https://testbench-sanity.usebruno.com"
function pre_request()
  bru.cookies.jar().setCookies(host,{
    {key="cookie_to_delete",value="will_be_deleted",path="/",secure=true},
    {key="cookie_to_keep",value="should_remain",path="/",secure=true}
  })
  print("Test cookies set up")
end
function post_response()
  local jar = bru.cookies.jar()
  print("Found " .. #jar.getCookies(host) .. " cookies before deletion")
  local c = jar.getCookie(host,"cookie_to_delete")
  test("cookie should exist before deletion", function()
    expect(c).to.Not.be.Nil()
    expect(c.key).to.equal("cookie_to_delete")
  end)
  jar.deleteCookie(host,"cookie_to_delete")
  print("Cookie deleted")
end
function tests()
  local jar = bru.cookies.jar()
  test("should have deleted the target cookie", function() expect(jar.getCookie(host,"cookie_to_delete")).to.be.Nil() end)
  test("should keep other cookies intact", function()
    local c = jar.getCookie(host,"cookie_to_keep")
    expect(c).to.Not.be.Nil()
    expect(c.key).to.equal("cookie_to_keep")
  end)
  jar.deleteCookie(host,"cookie_to_keep",function(err)
  test("should successfully delete with callback", function() expect(err).to.be.Nil() end)
  end)
  jar.clear()
end
