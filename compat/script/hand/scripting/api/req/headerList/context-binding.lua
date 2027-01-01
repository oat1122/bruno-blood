-- Pass callback context through all five list operations.
function tests()
  local h = req.headerList
  local function matches(row,i,rows,ctx) return row.key == ctx.target end
  test("each(fn, context) binds this", function()
    local ctx = {keys={}}
    h.each(function(row,i,rows,c) table.insert(c.keys,row.key) end,ctx)
    expect(ctx.keys).to.include("bruno")
    expect(ctx.keys).to.include("della")
  end)
  test("filter(fn, context) binds this", function()
    local r = h.filter(matches,{target="bruno"})
    expect(#r).to.equal(1)
    expect(r[1].value).to.equal("is-awesome")
  end)
  test("find(fn, context) binds this", function()
    local r = h.find(matches,{target="della"})
    expect(r).to.Not.be.Undefined()
    expect(r.value).to.equal("is-beautiful")
  end)
  test("map(fn, context) binds this", function()
    local r = h.map(function(row,i,rows,c) return c.prefix .. row.key end,{prefix="header-"})
    expect(r).to.include("header-bruno")
    expect(r).to.include("header-della")
  end)
  test("reduce(fn, accumulator, context) binds this", function()
    local r = h.reduce(function(acc,row,i,rows,c)
      return acc ~= "" and acc .. c.sep .. row.key or row.key
    end,"",{sep=", "})
    expect(r).to.include("bruno")
    expect(r).to.include("della")
  end)
end
