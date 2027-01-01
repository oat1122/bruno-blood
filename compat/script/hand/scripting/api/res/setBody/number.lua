-- Read back a replaced number.
function post_response() res.setBody(2) end
function tests()
  test("res.setBody(number)",function() expect(res.getBody()).to.eql(2) end)
end
