-- Read one custom header.
function tests()
  test("req.getHeader(name)",function() expect(req.getHeader("bruno")).to.equal("is-awesome") end)
end
