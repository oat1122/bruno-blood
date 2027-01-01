-- In developer mode check Web Crypto UUID generation and subtle APIs.
local uuid = require("uuid")
function pre_request()
  if bru.isSafeMode() then bru.runner.skipRequest() return end
end
function tests()
  test("crypto.randomUUID", function()
    expect(uuid.v4()).to.match("^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$")
  end)
end
