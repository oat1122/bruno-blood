-- Check the collection name.
function tests()
  test("Check if collection name is bruno-testbench", function() expect(bru.getCollectionName()).to.eql("bruno-testbench") end)
end
