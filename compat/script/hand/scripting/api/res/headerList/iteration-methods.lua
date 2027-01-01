-- Iterate, map and reduce response headers.
function tests()
  local h = res.headerList
  test("res.headerList.each(fn)", function()
    local keys = {}
    h.each(function(e) table.insert(keys,e.key) end)
    expect(keys).to.include("x-powered-by")
  end)
  test("res.headerList.map(fn)", function()
    local keys = h.map(function(e) return e.key end)
    expect(keys).to.be.an("array")
    expect(keys).to.include("x-powered-by")
  end)
  test("res.headerList.reduce(fn, initial)", function()
    local obj = h.reduce(function(a,e) a[e.key]=e.value return a end,{})
    expect(obj["x-powered-by"]).to.equal("Express")
  end)
end
