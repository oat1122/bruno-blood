-- Encode spaces and repeat array fields.
function pre_request()
  local obj = {key="value with spaces",name="bruno",array={"test","value"}}
  local fields = {"key=" .. obj.key:gsub(" ","%%20"),"name=" .. obj.name}
  for _,v in ipairs(obj.array) do table.insert(fields,"array=" .. v) end
  req.setBody(table.concat(fields,"&"))
end
function tests()
  local form = "key=value%20with%20spaces&name=bruno&array=test&array=value"
  test("req.setBody() with object - request body",function() expect(req.getBody()).to.eql(form) end)
  test("req.setBody() with object - response body",function() expect(res.getBody()).to.eql(form) end)
end
