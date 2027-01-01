-- Read the JSON reply as an object.
function tests()
  test("res.getBody()",function() expect(res.getBody()).to.eql({hello="bruno"}) end)
end
