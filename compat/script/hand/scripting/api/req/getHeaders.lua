-- Read both custom headers together.
function tests()
  test("req.getHeaders()",function()
    local h = req.getHeaders()
    expect(h.bruno).to.equal("is-awesome")
    expect(h.della).to.equal("is-beautiful")
  end)
end
