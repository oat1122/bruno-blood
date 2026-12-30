-- Choose form encoding with a header before setting pairs.
function pre_request()
  req.setHeader("content-type","application/x-www-form-urlencoded")
  local fields = {"key=value","name=bruno"}
  req.setBody(table.concat(fields,"&"))
end
function tests()
  test("req.setBody() - request body",function() expect(req.getBody()).to.eql("key=value&name=bruno") end)
  test("req.setBody() - response body",function() expect(res.getBody()).to.eql("key=value&name=bruno") end)
  test("Content-Type header is set correctly",function()
    expect(req.getHeader("content-type")).to.eql("application/x-www-form-urlencoded")
  end)
end
