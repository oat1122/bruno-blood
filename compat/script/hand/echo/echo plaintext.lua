-- Verify the literal text echo.
function tests()
  test("should return plain text",function() expect(res.getBody()).to.eql("hello") end)
end
