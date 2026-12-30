-- Read back a replaced boolean.
function post_response() res.setBody(true) end
function tests()
  test("res.setBody(boolean)",function() expect(res.getBody()).to.be.True() end)
end
