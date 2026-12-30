-- Clear both custom headers from the list and the raw object.
function pre_request() req.headerList.clear() end
function tests()
  test("req.headerList.clear() removes user-defined headers", function()
    for _,key in ipairs({"bruno","della"}) do
      expect(req.headerList.has(key)).to.be.False()
      expect(req.getHeaders()[key]).to.be.Undefined()
    end
  end)
end
