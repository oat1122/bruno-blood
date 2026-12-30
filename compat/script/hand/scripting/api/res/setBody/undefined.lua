-- Replace with nil and check for undefined.
function post_response() res.setBody(nil) end
function tests()
  test("res.setBody(undefined)",function() expect(res.getBody()).to.be.Undefined() end)
end
