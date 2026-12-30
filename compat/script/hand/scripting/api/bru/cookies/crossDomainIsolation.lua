-- Keep secure cookie sets separate by domain.
local a,b = "https://testbench-sanity.usebruno.com","https://other.example.com"
function pre_request()
  local jar = bru.cookies.jar()
  jar.clear()
  jar.setCookie(a,{key="domainA",value="valueA",path="/",secure=true})
  jar.setCookie(b,{key="domainB",value="valueB",path="/",secure=true})
end
function tests()
  local jar = bru.cookies.jar()
  local function keys(url)
    local out = {}
    for i,c in ipairs(jar.getCookies(url)) do out[i]=c.key end
    return out
  end
  test("cookies on domain A are not visible on domain B", function()
    local ka,kb = keys(a),keys(b)
    expect(ka).to.include("domainA")
    expect(ka).to.Not.include("domainB")
    expect(kb).to.include("domainB")
    expect(kb).to.Not.include("domainA")
  end)
  test("bru.cookies.get() only returns cookies for the current request URL", function() expect(bru.cookies.has("domainB")).to.be.False() end)
  test("jar.getCookie() respects domain isolation", function()
    local c = jar.getCookie(a,"domainA")
    expect(c).to.Not.be.Nil()
    expect(c.value).to.equal("valueA")
    expect(jar.getCookie(a,"domainB")).to.be.Nil()
  end)
  jar.clear()
end
