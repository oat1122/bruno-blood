-- Encode spaces and repeat array fields.
function pre_request()
  req.setBody({key="value with spaces",name="bruno",array={"test","value"}})
end
function tests()
  local form = "key=value%20with%20spaces&name=bruno&array=test&array=value"
  test("req.setBody() with object - request body",function() expect(req.getBody()).to.eql(form) end)
  test("req.setBody() with object - response body",function() expect(res.getBody()).to.eql(form) end)
end
