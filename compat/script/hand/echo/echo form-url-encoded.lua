-- Verify encoded interpolated fields and repeated keys in order.
function pre_request()
  bru.setVar("form-data-key","form-data-value")
  bru.setVar("form-data-stringified-object",json.encode({foo=123}))
end
function tests()
  test("form-urlencoded body with variables and duplicate keys",function()
    expect(res.getBody()).to.eql(table.concat({
      "form-data-key=form-data-value","form-data-stringified-object=%7B%22foo%22%3A123%7D",
      "key_1=value_1","key_2=value_2","key_1=value_3","key_2=value_4"
    },"&"))
  end)
end
