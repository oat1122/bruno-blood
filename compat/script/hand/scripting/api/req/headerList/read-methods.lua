-- Check values, entries, cardinality and positional lookup.
function tests()
  local h = req.headerList
  test("req.headerList.get(name)", function()
    expect(h.get("bruno")).to.equal("is-awesome")
    expect(h.get("della")).to.equal("is-beautiful")
    expect(h.get("nonexistent")).to.be.Undefined()
  end)
  test("req.headerList.one(name)", function()
    expect(h.one("bruno")).to.eql({key="bruno",value="is-awesome"})
    expect(h.one("nonexistent")).to.be.Undefined()
  end)
  test("req.headerList.all()", function()
    local all,keys = h.all(),{}
    expect(all).to.be.an("array")
    expect(#all).to.be.at.least(3)
    for i,row in ipairs(all) do keys[i]=row.key end
    for _,k in ipairs({"bruno","della","x-custom"}) do expect(keys).to.include(k) end
  end)
  test("req.headerList.count()", function() expect(h.count()).to.be.at.least(3) end)
  test("req.headerList.idx(index)", function()
    expect(h.idx(1)).to.eql(h.all()[1])
    expect(h.idx(100)).to.be.Undefined()
  end)
end
