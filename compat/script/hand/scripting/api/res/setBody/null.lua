-- Read back explicit JSON null.
function post_response() res.setBody(null) end
function tests()
  test("res.setBody(null)",function() expect(res.getBody()).to.be.Null() end)
end
