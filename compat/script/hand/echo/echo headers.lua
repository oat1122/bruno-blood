-- Check that the echo includes the lower-case custom header.
function tests()
  test("test headers",function()
    expect(res.getHeaders()).to.have.property("custom-header-string")
    expect(res.getHeaders()).to.have.property("custom-header-string","bruno")
  end)
end
