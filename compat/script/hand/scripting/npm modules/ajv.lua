-- Compile and validate JSON schemas with schema.compile in pre-request and tests.
local schema = require("schema")
function pre_request()
  local spec = {
    type = "object",
    properties = {
      name = { type = "string", minLength = 1 },
      age = { type = "integer", minimum = 0 },
      email = { type = "string" }
    },
    required = { "name", "age" }
  }
  local valid = { name = "Bruno User", age = 25, email = "fixture@example.invalid" }
  local validate = schema.compile(spec)
  local ok = validate(valid)
  local data = req.getBody()
  data.ajvValidation = { isValid = ok, validatedData = valid }
  req.setBody(data)
end
function tests()
  test("ajv should validate data correctly", function()
    local data = res.getBody()
    expect(data.hello).to.equal("bruno")
    expect(data.ajvValidation).to.be.an("object")
    expect(data.ajvValidation.isValid).to.be.True()
    expect(data.ajvValidation.validatedData.name).to.equal("Bruno User")
    expect(data.ajvValidation.validatedData.age).to.equal(25)
  end)
  test("ajv should be available in tests", function()
    local validate = schema.compile({ type = "number" })
    expect(validate(42)).to.be.True()
    expect(validate("not a number")).to.be.False()
  end)
end
