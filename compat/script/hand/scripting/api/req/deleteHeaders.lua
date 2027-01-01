-- Delete a list and look up the lower-case key.
function pre_request() req.deleteHeaders({"X-Frame-Options"}) end
function tests()
  test("req.deleteHeaders(names)",function() expect(req.getHeaders()["x-frame-options"]).to.be.Undefined() end)
end
