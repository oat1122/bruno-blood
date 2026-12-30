-- Verify framework and length in the response headers.
function tests()
  test("res.getHeaders(name)",function()
    local h = res.getHeaders()
    expect(h["x-powered-by"]).to.eql("Express")
    expect(h["content-length"]).to.eql("17")
  end)
end
