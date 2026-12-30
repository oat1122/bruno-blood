-- Save the selected environment name before sending.
function pre_request() bru.setVar("testEnvName", bru.getEnvName()) end
function tests()
  test("should get env name in scripts", function() expect(bru.getVar("testEnvName")).to.equal("Prod") end)
end
