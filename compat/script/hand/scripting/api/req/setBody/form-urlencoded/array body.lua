-- Send ordered form pairs including duplicate keys and falsey values.
function pre_request()
  local rows = {
    {name="empty",value=""},{name="null",value=null},{name="undefined",value=nil},
    {name="zero",value=0},{name="false",value=false},{name="",value="empty_key"},
    {name="key",value="value1"},{name="name",value="bruno"},{name="key",value="value2"}
  }
  local fields = {}
  for i,row in ipairs(rows) do
    local value = row.value
    if value == nil or value == null then value = "" end
    fields[i] = row.name .. "=" .. tostring(value)
  end
  req.setBody(table.concat(fields,"&"))
end
function tests()
  local form = "empty=&null=&undefined=&zero=0&false=false&=empty_key&key=value1&name=bruno&key=value2"
  test("req.setBody() with edge cases - request body",function() expect(req.getBody()).to.eql(form) end)
  test("req.setBody() with edge cases - response body",function() expect(res.getBody()).to.eql(form) end)
end
