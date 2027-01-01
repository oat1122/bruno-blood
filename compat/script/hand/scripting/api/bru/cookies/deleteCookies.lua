-- Delete cookies visible at a URL and check via callback.
local host = "https://testbench-sanity.usebruno.com"
function pre_request()
  local jar = bru.cookies.jar()
  jar.setCookies(host,{
    {key="test_cookie_1",value="value1",path="/",httpOnly=false,secure=true},
    {key="test_cookie_2",value="value2",path="/",httpOnly=true,secure=true},
    {key="test_cookie_3",value="value3",path="/api",httpOnly=false,secure=true}
  })
  print("Test cookies set up successfully in pre-request script")
  print(#jar.getCookies(host) .. " cookies set for domain")
end
function post_response()
  local jar = bru.cookies.jar()
  local before = jar.getCookies(host)
  test("cookies should exist before clearing", function()
    expect(before).to.be.an("array")
    expect(#before).to.be.greaterThan(0)
  end)
  if #before==0 then error("No cookies found to delete - setup may have failed") end
  jar.deleteCookies(host)
  print("deleteCookies operation completed in post-response")
  print("Found " .. #jar.getCookies(host) .. " cookies after deletion")
end
function tests()
  local jar = bru.cookies.jar()
  jar.getCookies(host,function(err,rows)
    if err then error(err.message) end
  test("should have no cookies remaining after deletion", function()
    expect(rows).to.be.an("array")
    expect(#rows).to.equal(0)
    print("✓ Confirmed: no cookies remain for domain after deleteCookies")
  end)
  end)
  jar.clear()
end
