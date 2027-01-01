-- In developer mode check URL parsing, rewriting and repeated query values.
function pre_request()
  if bru.isSafeMode() then bru.runner.skipRequest() return end
end
function tests()
  test("URL parsing", function()
    local u = URL("https://user:fixture@example.invalid:8080/path?foo=bar#hash")
    local expected = {protocol="https:",hostname="example.com",port="8080",pathname="/path",search="?foo=bar",
      hash="#hash",username="user",password="pass",origin="https://example.com:8080"}
    for k,v in pairs(expected) do expect(u[k]).to.equal(v) end
  end)
  test("URL modification", function()
    local u = URL("https://example.com")
    u.pathname="/api/v1"
    u.searchParams.set("key","value")
    expect(u.toString()).to.equal("https://example.com/api/v1?key=value")
  end)
  test("URLSearchParams", function()
    local p = URLSearchParams("foo=1&bar=2&foo=3")
    expect(p.get("foo")).to.equal("1")
    expect(p.getAll("foo")).to.deep.equal({"1","3"})
    expect(p.has("bar")).to.equal(true)
    expect(p.has("missing")).to.equal(false)
    p.set("bar","updated")
    p.delete("foo")
    p.append("new","value")
    expect(p.toString()).to.equal("bar=updated&new=value")
  end)
end
