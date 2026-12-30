-- Check default Accept and the runtime user-agent prefix.
function tests()
  test("sends Accept header with application/json by default",function()
    local a = res.getHeaders().accept
    expect(a).to.be.a("string")
    expect(a).to.include("application/json")
  end)
  test("sends User-Agent header with bruno-runtime prefix",function()
    local u = res.getHeaders()["user-agent"]
    expect(u).to.be.a("string")
    expect(u).to.match("^bruno-runtime/")
  end)
end
