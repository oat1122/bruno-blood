-- Preserve two secure HTTP-only cookies on different paths.
local host = "https://example.com"
function pre_request()
  local js = require("js")
  bru.cookies.jar().setCookies(host,{
    {key="auth",value="abc123",path="/path",httpOnly=true,secure=true,expires=js.Date.now()+86400000},
    {key="session",value="xyz789",path="/foo",httpOnly=true,secure=true}
  })
  print("Multiple cookies set successfully in pre-request script")
end
function tests()
  local jar = bru.cookies.jar()
  local function verify(c,key,value,path)
    expect(c.key).to.equal(key)
    expect(c.value).to.equal(value)
    expect(c.path).to.equal(path)
    expect(c.httpOnly).to.be.True()
    expect(c.secure).to.be.True()
    expect(c.domain).to.include("example.com")
  end
  test("should have set multiple cookies successfully", function() print("Verifying cookies set in pre-request script") end)
  local auth = jar.getCookie(host .. "/path","auth")
  test("should retrieve first cookie with correct properties", function()
    verify(auth,"auth","abc123","/path")
    print("Auth cookie verified:",auth)
  end)
  local session = jar.getCookie(host .. "/foo","session")
  test("should retrieve second cookie with correct properties", function()
    expect(session).to.Not.be.Nil()
    if session then
      verify(session,"session","xyz789","/foo")
      print("Session cookie verified:",session)
    end
  end)
  jar.clear()
end
