-- Validate the echoed JSON body against a schema using schema.validate.
local schema = require("schema")
function tests()
  local spec = {
    type = "object",
    properties = { name = { type = "string" }, age = { type = "number" } }
  }
  local ok = schema.validate(res.getBody(), spec)
  test("Response body matches expected schema", function()
    expect(ok, schema.error and schema.error.message or "").to.be.True()
  end)
end
