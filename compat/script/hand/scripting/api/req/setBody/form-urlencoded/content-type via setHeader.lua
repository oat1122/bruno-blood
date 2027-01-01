-- Choose form encoding with a header before setting pairs.
function pre_request()
  req.setHeader("content-type","application/x-www-form-urlencoded")
  req.setBody({{name="key",value="value"},{name="name",value="bruno"}})
end
function tests()
  test("req.setBody() - request body",function() expect(req.getBody()).to.eql("key=value&name=bruno") end)
  test("req.setBody() - response body",function() expect(res.getBody()).to.eql("key=value&name=bruno") end)
  test("Content-Type header is set correctly",function()
    expect(req.getHeader("content-type")).to.eql("application/x-www-form-urlencoded")
  end)
end
