-- Redirect the request to ping in the pre-request script.
function pre_request() req.setUrl("https://testbench-sanity.usebruno.com/ping") end
function tests()
  test("req.setUrl()",function() expect(req.getUrl()).to.equal("https://testbench-sanity.usebruno.com/ping") end)
end
