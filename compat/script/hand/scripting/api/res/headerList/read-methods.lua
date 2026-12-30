-- Check single and bulk reads, including absent names.
function tests()
  local h = res.headerList
  test("res.headerList.get(name)", function()
    expect(h.get("x-powered-by")).to.equal("Express")
    expect(h.get("nonexistent")).to.be.Undefined()
  end)
  test("res.headerList.one(name)", function()
    expect(h.one("x-powered-by")).to.eql({key="x-powered-by",value="Express"})
    expect(h.one("nonexistent")).to.be.Undefined()
  end)
  test("res.headerList.all()", function()
    local all,keys = h.all(),{}
    expect(all).to.be.an("array")
    expect(#all).to.be.at.least(1)
    for i,e in ipairs(all) do keys[i]=e.key end
    expect(keys).to.include("x-powered-by")
  end)
  test("res.headerList.count()", function() expect(h.count()).to.be.at.least(1) end)
end
