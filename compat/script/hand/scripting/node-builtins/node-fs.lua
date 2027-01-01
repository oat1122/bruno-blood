-- In developer mode check Node filesystem helpers.
function pre_request()
  if bru.isSafeMode() then bru.runner.skipRequest() return end
end
function tests()
  local fs = require("node:fs")
  test("fs.existsSync", function() expect(fs.existsSync("/nonexistent")).to.equal(false) end)
end
