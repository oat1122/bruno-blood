-- Read the request name.
function tests()
  test("Check if request name is getName",function() expect(req.getName()).to.eql("getName") end)
end
