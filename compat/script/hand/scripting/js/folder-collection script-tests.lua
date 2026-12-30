-- Read both inherited headers.
function tests()
  local collection = req.getHeader("collection-header")
  local folder = req.getHeader("folder-header")
  test("should get the header value set at collection level", function()
    expect(collection).to.equal("collection-header-value")
  end)
  test("should get the header value set at folder level", function()
    expect(folder).to.equal("folder-header-value")
  end)
end
