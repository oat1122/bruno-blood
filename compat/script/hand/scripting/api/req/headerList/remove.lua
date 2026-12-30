-- Remove by name, predicate and pair while keeping the extra header.
function pre_request()
  req.headerList.remove("bruno")
  req.headerList.remove(function(h) return h.key=="della" end)
  req.headerList.remove({key="x-custom",value="test-value"})
end
function tests()
  test("req.headerList.remove(name) - by string", function() expect(req.getHeader("bruno")).to.be.Undefined() end)
  test("req.headerList.remove(predicate) - by function", function() expect(req.getHeader("della")).to.be.Undefined() end)
  test("req.headerList.remove(object) - by object", function() expect(req.getHeader("x-custom")).to.be.Undefined() end)
  test("req.headerList.remove does not affect other headers", function() expect(req.getHeader("x-extra")).to.equal("extra-value") end)
end
