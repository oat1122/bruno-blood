-- Clear collection variables twice, then restore the snapshot.
function pre_request()
  bru.setCollectionVar("testDelAllCollectionA","a")
  bru.setCollectionVar("testDelAllCollectionB","b")
end

function tests()
  local saved = bru.getAllCollectionVars()
  bru.deleteAllCollectionVars()
  test("should delete all collection vars", function()
    expect(bru.getCollectionVar("testDelAllCollectionA")).to.be.Undefined()
    expect(bru.getCollectionVar("testDelAllCollectionB")).to.be.Undefined()
  end)
  test("should not throw when called on empty scope", function()
    expect(bru.deleteAllCollectionVars).to.Not.throw()
  end)
  for k,v in pairs(saved) do bru.setCollectionVar(k,v) end
end
