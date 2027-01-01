-- Read the server framework header.
function tests()
  test("res.getHeader(name)",function() expect(res.getHeader("x-powered-by")).to.eql("Express") end)
end
