-- Read the first path parameter.
function tests()
  test("req.getPathParams()",function()
    local p = req.getPathParams()[1]
    expect(p.name).to.equal("pathParam")
    expect(p.value).to.equal("ping")
  end)
end
