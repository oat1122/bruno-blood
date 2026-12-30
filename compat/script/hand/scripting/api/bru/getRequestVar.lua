-- Read the request's own variable.
function tests()
  test("should get request var in scripts", function() expect(bru.getRequestVar("request-var")).to.equal("request-var-value") end)
end
