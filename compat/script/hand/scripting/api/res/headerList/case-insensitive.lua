-- Find the framework header using mixed case.
function tests()
  local h = res.headerList
  local keys = {"X-Powered-By","x-powered-by","X-POWERED-BY"}
  test("res.headerList.get() is case-insensitive", function() for _,k in ipairs(keys) do expect(h.get(k)).to.equal("Express") end end)
  test("res.headerList.one() is case-insensitive", function()
    local row = h.one(keys[3])
    expect(row).to.Not.be.Undefined()
    expect(row.value).to.equal("Express")
  end)
  test("res.headerList.has() is case-insensitive", function()
    for _,k in ipairs(keys) do expect(h.has(k)).to.be.True() end
    expect(h.has(keys[2],"Express")).to.be.True()
    expect(h.has(keys[3],"wrong")).to.be.False()
  end)
  test("res.headerList.indexOf() is case-insensitive with string", function()
    expect(h.indexOf(keys[2])).to.be.at.least(1)
    expect(h.indexOf(keys[3])).to.be.at.least(1)
    expect(h.indexOf("nonexistent")).to.equal(-1)
  end)
end
