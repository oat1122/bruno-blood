-- Preserve the source's false expectation despite its test title.
function pre_request()
  test("bru.isSafeMode() returns true in safe mode", function() expect(bru.isSafeMode()).to.be.False() end)
end
