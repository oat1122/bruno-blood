-- Look for a cookie in the echoed request headers.
function pre_request()
  bru.cookies.jar().setCookie("https://echo.usebruno.com",{key="auth",value="token123",path="/",secure=false})
end
function tests()
  local header = res.getHeader("cookie")
  test("should attach auth cookie in request headers", function()
    expect(header).to.be.a("string")
    expect(header).to.include("auth=token123")
  end)
  bru.cookies.jar().clear()
end
