-- Read HTTP 200.
function tests()
  test("res.getStatus()",function() expect(res.getStatus()).to.equal(200) end)
end
