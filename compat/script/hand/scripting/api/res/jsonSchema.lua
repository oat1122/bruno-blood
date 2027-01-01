-- Check expect(...).to.have.jsonSchema across keywords, options, formats and negations.
function tests()
  local function one(key, prop) return { type = "object", properties = { [key] = prop }, required = { key } } end
  local function rejected(fn) expect(pcall(fn)).to.be.False() end

  test("Basic object with properties and required", function()
    expect(res.getBody()).to.have.jsonSchema({
      type = "object",
      properties = {
        name = { type = "string" }, age = { type = "number" }, email = { type = "string" },
        status = { type = "string" }, score = { type = "number" }, isVerified = { type = "boolean" },
        tags = { type = "array" }, address = { type = "object" }
      },
      required = { "name", "age", "email" }
    })
  end)
  test("Nested object validation", function()
    expect(res.getBody()).to.have.jsonSchema({
      type = "object",
      properties = {
        address = {
          type = "object",
          properties = { street = { type = "string" }, city = { type = "string" }, zip = { type = "string" } },
          required = { "street", "city", "zip" }
        }
      }
    })
  end)
  test("Array items validation", function()
    expect(res.getBody()).to.have.jsonSchema({
      type = "object", properties = { tags = { type = "array", items = { type = "string" } } }
    })
  end)
  test("String pattern (regex)", function()
    expect(res.getBody()).to.have.jsonSchema({
      type = "object", properties = { email = { type = "string", pattern = "^[^@]+@[^@]+\\.[^@]+$" } }
    })
  end)
  test("Enum validation", function()
    expect(res.getBody()).to.have.jsonSchema({
      type = "object", properties = { status = { type = "string", enum = { "active", "inactive", "pending" } } }
    })
  end)
  test("Number range (minimum/maximum)", function()
    expect(res.getBody()).to.have.jsonSchema({
      type = "object", properties = { age = { type = "number", minimum = 0, maximum = 150 } }
    })
  end)
  test("String length constraints (minLength/maxLength)", function()
    expect(res.getBody()).to.have.jsonSchema({
      type = "object", properties = { name = { type = "string", minLength = 1, maxLength = 100 } }
    })
  end)
  test("allOf composition", function()
    expect(res.getBody()).to.have.jsonSchema({
      allOf = { one("name", { type = "string" }), one("age", { type = "number" }) }
    })
  end)
  test("anyOf composition", function()
    expect(res.getBody()).to.have.jsonSchema({
      type = "object", properties = { score = { anyOf = { { type = "number" }, { type = "string" } } } }
    })
  end)
  test("jsonSchema with ajvOptions - allErrors", function()
    expect(res.getBody()).to.have.jsonSchema({
      type = "object", properties = { name = { type = "string" }, age = { type = "number" } }, required = { "name", "age" }
    }, { allErrors = true })
  end)
  test("jsonSchema with ajvOptions - format validation with allErrors", function()
    expect(res.getBody()).to.have.jsonSchema({
      type = "object",
      properties = { email = { type = "string", format = "email" }, website = { type = "string", format = "uri" } },
      required = { "email", "website" }
    }, { allErrors = true })
  end)
  test("jsonSchema with ajvOptions - format rejection with allErrors", function()
    expect(res.getBody()).to.Not.have.jsonSchema({
      type = "object",
      properties = { name = { type = "string", format = "email" }, age = { type = "string", format = "uri" } },
      required = { "name", "age" }
    }, { allErrors = true })
  end)
  test("jsonSchema with ajvOptions - additionalProperties false", function()
    expect(res.getBody()).to.Not.have.jsonSchema({
      type = "object", properties = { name = { type = "string" } }, additionalProperties = false
    }, { allErrors = true })
  end)
  test("jsonSchema with ajvOptions - coerceTypes allows string as number", function()
    local spec = one("zip", { type = "integer" })
    expect(res.getBody().address).to.Not.have.jsonSchema(spec)
    expect(res.getBody().address).to.have.jsonSchema(spec, { coerceTypes = true })
  end)
  test("jsonSchema with ajvOptions - coerceTypes allows number as string", function()
    local spec = one("age", { type = "string" })
    expect(res.getBody()).to.Not.have.jsonSchema(spec)
    expect(res.getBody()).to.have.jsonSchema(spec, { coerceTypes = true })
  end)
  test("jsonSchema with ajvOptions - strict false allows unknown keywords", function()
    local spec = one("name", { type = "string", customKeyword = true })
    expect(function() expect(res.getBody()).to.have.jsonSchema(spec) end).to.throw("JSON schema compile error")
    expect(res.getBody()).to.have.jsonSchema(spec, { strict = false })
  end)

  local valid_formats = {
    { "format: email - valid email", "email", "string", "email" },
    { "format: uri - valid URI", "website", "string", "uri" },
    { "format: date-time - valid ISO 8601 date-time", "createdAt", "string", "date-time" },
    { "format: date - valid date", "birthDate", "string", "date" },
    { "format: time - valid time", "loginTime", "string", "time" },
    { "format: ipv4 - valid IPv4 address", "ipv4", "string", "ipv4" },
    { "format: ipv6 - valid IPv6 address", "ipv6", "string", "ipv6" },
    { "format: uuid - valid UUID", "id", "string", "uuid" },
    { "format: byte - valid base64 string", "encodedData", "string", "byte" },
    { "format: int32 - valid 32-bit integer", "int32Val", "integer", "int32" },
    { "format: int64 - valid 64-bit integer", "int64Val", "integer", "int64" },
    { "format: float - valid float", "floatVal", "number", "float" },
    { "format: double - valid double", "doubleVal", "number", "double" },
    { "format: duration - valid ISO 8601 duration", "duration", "string", "duration" },
    { "format: hostname - valid hostname", "hostname", "string", "hostname" },
    { "format: regex - valid regex pattern", "regexPattern", "string", "regex" },
    { "format: json-pointer - valid JSON pointer", "jsonPointer", "string", "json-pointer" },
    { "format: uri-reference - valid URI reference", "uriRef", "string", "uri-reference" },
    { "format: uri-template - valid URI template", "uriTemplate", "string", "uri-template" }
  }
  for _, row in ipairs(valid_formats) do
    test(row[1], function() expect(res.getBody()).to.have.jsonSchema(one(row[2], { type = row[3], format = row[4] })) end)
  end
  test("Multiple formats in one schema", function()
    expect(res.getBody()).to.have.jsonSchema({
      type = "object",
      properties = {
        email = { type = "string", format = "email" }, website = { type = "string", format = "uri" },
        createdAt = { type = "string", format = "date-time" }, ipv4 = { type = "string", format = "ipv4" },
        id = { type = "string", format = "uuid" }, encodedData = { type = "string", format = "byte" },
        int32Val = { type = "integer", format = "int32" }, floatVal = { type = "number", format = "float" },
        duration = { type = "string", format = "duration" }, hostname = { type = "string", format = "hostname" }
      },
      required = { "email", "website", "createdAt", "ipv4", "id", "encodedData", "int32Val", "floatVal", "duration", "hostname" }
    })
  end)

  local invalid_formats = {
    { "format: email - rejects non-email string", "name", "string", "email" },
    { "format: uri - rejects non-URI string", "name", "string", "uri" },
    { "format: date-time - rejects plain date string", "birthDate", "string", "date-time" },
    { "format: ipv4 - rejects non-IP string", "name", "string", "ipv4" },
    { "format: uuid - rejects non-UUID string", "name", "string", "uuid" },
    { "format: byte - rejects non-base64 string", "email", "string", "byte" },
    { "format: int32 - rejects value exceeding 32-bit range", "int64Val", "integer", "int32" },
    { "format: float - rejects non-number field", "name", "number", "float" },
    { "format: duration - rejects non-duration string", "name", "string", "duration" },
    { "format: hostname - rejects invalid hostname", "email", "string", "hostname" },
    { "format: json-pointer - rejects non-pointer string", "name", "string", "json-pointer" },
    { "format: date - rejects non-date string", "name", "string", "date" },
    { "format: time - rejects non-time string", "name", "string", "time" },
    { "format: ipv6 - rejects non-IPv6 string", "name", "string", "ipv6" },
    { "format: int64 - rejects non-integer field", "name", "integer", "int64" },
    { "format: double - rejects non-number field", "name", "number", "double" },
    { "format: regex - rejects invalid regex pattern", "invalidRegex", "string", "regex" },
    { "format: uri-reference - rejects invalid URI reference string", "invalidRegex", "string", "uri-reference" },
    { "format: uri-template - rejects invalid URI template string", "invalidUriTemplate", "string", "uri-template" }
  }
  for _, row in ipairs(invalid_formats) do
    test(row[1], function() expect(res.getBody()).to.Not.have.jsonSchema(one(row[2], { type = row[3], format = row[4] })) end)
  end

  test("Type mismatch - schema expects array, response is object", function()
    rejected(function() expect(res.getBody()).to.have.jsonSchema({ type = "array" }) end)
  end)
  test("Missing required field", function()
    rejected(function() expect(res.getBody()).to.have.jsonSchema({ type = "object", required = { "nonExistentField" } }) end)
  end)
  test("additionalProperties false rejects extra fields", function()
    rejected(function() expect(res.getBody()).to.have.jsonSchema({
      type = "object", properties = { name = { type = "string" } }, additionalProperties = false
    }) end)
  end)
  test("Enum mismatch", function()
    rejected(function() expect(res.getBody()).to.have.jsonSchema(one("status", { type = "string", enum = { "deleted", "archived" } })) end)
  end)
  test("Pattern mismatch - name does not match digits-only", function()
    rejected(function() expect(res.getBody()).to.have.jsonSchema(one("name", { type = "string", pattern = "^[0-9]+$" })) end)
  end)
  test("Malformed schema - invalid type throws assertion error", function()
    expect(function() expect(res.getBody()).to.have.jsonSchema({ type = "invalidType" }) end).to.throw("JSON schema compile error")
  end)

  for _, prefix in ipairs({ ".not", "not.to.have", "to.have.not" }) do
    test(prefix .. " with mismatched type - body is object, not array", function()
      expect(res.getBody()).to.Not.have.jsonSchema({ type = "array" })
    end)
    test(prefix .. " with missing required field", function()
      expect(res.getBody()).to.Not.have.jsonSchema({ type = "object", required = { "nonExistent" } })
    end)
    test(prefix .. " fails when schema actually matches", function()
      rejected(function() expect(res.getBody()).to.Not.have.jsonSchema({ type = "object" }) end)
    end)
  end
end
