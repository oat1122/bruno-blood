-- Remove one named header before sending.
function pre_request() req.deleteHeader("bruno") end
function tests()
  test("req.deleteHeader(name)",function() expect(req.getHeader("bruno")).to.be.Undefined() end)
end
