-- Check the literal production host.
function tests()
  test("should get env var in scripts", function() expect(bru.getEnvVar("host")).to.equal("https://testbench-sanity.usebruno.com") end)
end
