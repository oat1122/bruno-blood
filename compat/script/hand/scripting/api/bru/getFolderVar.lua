-- Read a parent folder variable.
function tests()
  test("should get folder var in scripts", function() expect(bru.getFolderVar("folder-var")).to.equal("folder-var-value") end)
end
