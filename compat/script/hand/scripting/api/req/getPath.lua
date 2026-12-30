-- Read the path without the query.
function tests()
  test("req.getPath()",function() expect(req.getPath()).to.equal("/api/users/123") end)
end
