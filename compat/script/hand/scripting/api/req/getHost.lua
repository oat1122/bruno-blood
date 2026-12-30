-- Check the production host without its scheme.
function tests()
  test("req.getHost()",function() expect(req.getHost()).to.equal("testbench-sanity.usebruno.com") end)
end
