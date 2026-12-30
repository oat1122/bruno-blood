-- Transform request headers into an object, text and JSON entries.
function tests()
  local h = req.headerList
  test("req.headerList.toObject()", function()
    local obj = h.toObject()
    expect(obj).to.be.an("object")
    expect(obj.bruno).to.equal("is-awesome")
    expect(obj.della).to.equal("is-beautiful")
  end)
  test("req.headerList.toString()", function()
    local s = h.toString()
    expect(s).to.be.a("string")
    expect(s).to.include("bruno: is-awesome")
    expect(s).to.include("della: is-beautiful")
  end)
  test("req.headerList.toJSON()", function()
    local rows,found = h.toJSON()
    expect(rows).to.be.an("array")
    for _,row in ipairs(rows) do if row.key=="bruno" then found=row break end end
    expect(found).to.eql({key="bruno",value="is-awesome"})
  end)
end
