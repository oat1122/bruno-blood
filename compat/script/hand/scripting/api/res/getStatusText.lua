-- Read the success reason phrase.
function tests()
  test("res.getStatusText()",function() expect(res.getStatusText()).to.equal("OK") end)
end
