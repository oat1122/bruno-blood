-- Generate a UUID v4 in pre-request and check its format in tests.
local uuid = require("uuid")
function pre_request()
  bru.setVar("uuid-test-id", uuid.v4())
end
function tests()
  test("uuid var", function()
    local id = bru.getVar("uuid-test-id")
    local ok = id:lower():match("^%x%x%x%x%x%x%x%x%-%x%x%x%x%-4%x%x%x%-[89ab]%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$") ~= nil
    bru.setVar("uuid-test-id", null)
    expect(ok).to.eql(true)
  end)
end
