-- Generate a nanoid in pre-request and check its format in tests.
local uuid = require("uuid")
function pre_request()
  bru.setVar("nanoid-test-id", uuid.nanoid())
end
function tests()
  test("nanoid var", function()
    local id = bru.getVar("nanoid-test-id")
    local ok = id:match("^[%w_%-]+$") ~= nil and #id == 21
    bru.setVar("nanoid-test-id", null)
    expect(ok).to.eql(true)
  end)
end
