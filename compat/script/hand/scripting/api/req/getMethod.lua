-- Read the GET verb.
function tests()
  test("req.getMethod()()",function() expect(req.getMethod()).to.equal("GET") end)
end
