-- Change the HTTP verb to GET.
function pre_request() req.setMethod("GET") end
function tests()
  test("req.setMethod()()",function() expect(req.getMethod()).to.equal("GET") end)
end
