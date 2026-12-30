-- Check a path-scoped cookie individually and in the domain list.
local host = "https://testbench-sanity.usebruno.com"
function pre_request()
  bru.cookies.jar().setCookie(host,{key="auth",value="1234",path="/path"})
  print("Cookie set successfully in pre-request script")
end
function tests()
  local jar = bru.cookies.jar()
  test("should have set cookie successfully", function() print("Verifying cookie set in pre-request script") end)
  local c = jar.getCookie(host .. "/path","auth")
  test("should retrieve the set cookie with correct properties", function()
    expect(c.key).to.equal("auth")
    expect(c.value).to.equal("1234")
    expect(c.path).to.equal("/path")
    expect(c.domain).to.include("usebruno.com")
    print("Retrieved and verified cookie:",c)
  end)
  local all = jar.getCookies(host .. "/path")
  test("should find the cookie in domain cookie list", function()
    expect(all).to.be.an("array")
    expect(#all).to.be.at.least(1)
    local found,rows = nil,{}
    for i,row in ipairs(all) do
      if row.key=="auth" then found=row end
      rows[i]={key=row.key,value=row.value,path=row.path}
    end
    expect(found).to.Not.be.Undefined()
    expect(found.value).to.equal("1234")
    print("All cookies for domain:",rows)
  end)
  jar.clear()
end
