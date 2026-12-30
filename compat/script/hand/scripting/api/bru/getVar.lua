-- Read the runtime value from setVar.
function tests()
  test("should get var in scripts", function() expect(bru.getVar("testSetVar")).to.equal("bruno-test-87267") end)
end
