-- Check that elapsed time is a positive number.
function tests()
  test("res.getResponseTime()",function()
    local t = res.getResponseTime()
    expect(type(t)).to.eql("number")
    expect(t>0).to.be.True()
  end)
end
