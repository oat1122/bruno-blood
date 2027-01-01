-- Associate a redirect cookie with the first host.
function tests()
  local jar = bru.cookies.jar()
  local c = jar.getCookie("http://localhost:8081","foo")
  test("should store redirect cookie under initial request domain", function()
    expect(c).to.Not.be.Undefined()
    expect(c.key).to.equal("foo")
    expect(c.value).to.equal("bar")
  end)
  jar.clear()
end
