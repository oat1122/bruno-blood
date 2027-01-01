-- Verify query ordering.
function tests()
  test("req.getQueryString()",function() expect(req.getQueryString()).to.equal("page=1&limit=10&sort=desc") end)
end
