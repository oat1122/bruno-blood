-- Transform response headers into an object, text and JSON entries.
function tests()
  local h = res.headerList
  test("res.headerList.toObject()", function()
    local obj = h.toObject()
    expect(obj).to.be.an("object")
    expect(obj["x-powered-by"]).to.equal("Express")
  end)
  test("res.headerList.toString()", function()
    local s = h.toString()
    expect(s).to.be.a("string")
    expect(s).to.include("x-powered-by: Express")
  end)
  test("res.headerList.toJSON()", function()
    local rows,found = h.toJSON()
    expect(rows).to.be.an("array")
    for _,e in ipairs(rows) do if e.key=="x-powered-by" then found=e break end end
    expect(found).to.eql({key="x-powered-by",value="Express"})
  end)
end
