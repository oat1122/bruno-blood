-- Read back replacement text.
function post_response() res.setBody("hello from post-res") end
function tests()
  test("res.setBody(string)",function() expect(res.getBody()).to.eql("hello from post-res") end)
end
