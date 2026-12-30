-- Set and read one header.
function pre_request() req.setHeader("bruno","is-the-future") end
function tests()
  test("req.setHeader(name)",function() expect(req.getHeader("bruno")).to.equal("is-the-future") end)
end
