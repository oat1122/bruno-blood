-- Preserve an already encoded form.
function pre_request() req.setBody("key=value&name=bruno") end
function tests()
  test("req.setBody() with string format - request body",function() expect(req.getBody()).to.eql("key=value&name=bruno") end)
  test("req.setBody() with string format - response body",function() expect(res.getBody()).to.eql("key=value&name=bruno") end)
end
