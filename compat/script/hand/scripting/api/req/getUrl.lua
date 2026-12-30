-- Check the full ping URL.
function tests()
  test("req.getUrl()",function() expect(req.getUrl()).to.equal("https://testbench-sanity.usebruno.com/ping") end)
end
