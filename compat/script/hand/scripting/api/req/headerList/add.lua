-- Add and upsert new and existing keys.
function pre_request()
  req.headerList.add({key="x-added",value="via-add"})
  req.headerList.upsert({key="x-upserted",value="via-upsert"})
  req.headerList.upsert({key="bruno",value="is-the-best"})
end
function tests()
  test("req.headerList.add(item)", function() expect(req.getHeader("x-added")).to.equal("via-add") end)
  test("req.headerList.upsert(item) - new header", function() expect(req.getHeader("x-upserted")).to.equal("via-upsert") end)
  test("req.headerList.upsert(item) - overwrite existing", function() expect(req.getHeader("bruno")).to.equal("is-the-best") end)
end
