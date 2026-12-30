-- Expect one XML child as a list.
function tests()
  test("should return parsed xml",function() expect(res.getBody()).to.eql({hello={world={"bruno"}}}) end)
end
