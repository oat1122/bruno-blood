-- Load collection-local lib/math without .js extension and call its sibling helper.
function pre_request()
  local math_lib = require("lib/math")
  local body = req.getBody()
  body.sum = math_lib.sum(body.a, body.b)
  body.areaOfCircle = math_lib.areaOfCircle(2)
  req.setBody(body)
end
function tests()
  test("should return json", function()
    expect(res.getBody()).to.eql({ a = 1, b = 2, sum = 3, areaOfCircle = 12.56 })
  end)
end
