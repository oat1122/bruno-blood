-- Retrieve a list and inspect each key, value and domain.
local host = "https://testbench-sanity.usebruno.com"
function pre_request()
  local jar = bru.cookies.jar()
  jar.clear()
  jar.setCookies(host,{
    {key="session",value="abc123",path="/",secure=true},
    {key="token",value="xyz789",path="/",secure=true}
  })
end
function tests()
  local jar = bru.cookies.jar()
  jar.getCookies(host,function(err,rows)
    if err then error(err.message) end
  test("should successfully retrieve cookies array", function()
    expect(err).to.be.Nil()
    expect(rows).to.Not.be.Nil()
    expect(rows).to.be.an("array")
    print("Retrieved cookies count:",#rows)
  end)
  test("should have valid cookie structure in array", function()
    for i,c in ipairs(rows) do
      expect(c).to.have.property("key")
      expect(c).to.have.property("value")
      expect(c.key).to.be.a("string")
      expect(c.value).to.be.a("string")
      expect(c.domain).to.include("usebruno.com")
      print("Cookie " .. i .. ":",c)
    end
  end)
  test("should contain expected cookie properties", function()
    local keys = json.array({})
    for i,c in ipairs(rows) do keys[i]=c.key end
    expect(keys).to.be.an("array")
    print("Found cookie keys:",keys)
  end)
  end)
  jar.clear()
end
