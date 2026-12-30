-- Read a field of the replacement object.
function post_response() res.setBody({hello="hello from post-res"}) end
function tests()
  test("res.setBody(object)",function() expect(res.getBody().hello).to.eql("hello from post-res") end)
end
