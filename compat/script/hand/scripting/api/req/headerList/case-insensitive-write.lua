-- Replace and remove mixed-case names via lower-case keys.
function pre_request()
  req.headerList.upsert({key="x-custom",value="updated"})
  req.headerList.remove("x-remove-me")
end
function tests()
  test("upsert() replaces header case-insensitively", function()
    expect(req.headerList.get("x-custom")).to.equal("updated")
    expect(req.getHeader("X-Custom")).to.be.Undefined()
    expect(req.getHeader("x-custom")).to.equal("updated")
  end)
  test("remove() deletes header case-insensitively", function()
    expect(req.headerList.has("X-Remove-Me")).to.be.False()
    expect(req.headerList.has("x-remove-me")).to.be.False()
  end)
end
