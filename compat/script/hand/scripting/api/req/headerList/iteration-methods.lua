-- Iterate keys, map values and reduce to a dictionary.
function tests()
  local h = req.headerList
  test("req.headerList.each(fn)", function()
    local keys = {}
    h.each(function(e) table.insert(keys,e.key) end)
    expect(keys).to.include("bruno")
    expect(keys).to.include("della")
  end)
  test("req.headerList.map(fn)", function()
    local values = h.map(function(e) return e.value end)
    expect(values).to.be.an("array")
    expect(values).to.include("is-awesome")
    expect(values).to.include("is-beautiful")
  end)
  test("req.headerList.reduce(fn, initial)", function()
    local r = h.reduce(function(a,e) a[e.key]=e.value return a end,{})
    expect(r.bruno).to.equal("is-awesome")
    expect(r.della).to.equal("is-beautiful")
  end)
end
