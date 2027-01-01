-- Load collection-local lib/math and compute sum before echoing JSON.
function pre_request()
  local math_lib = require("lib/math")
  local body = req.getBody()
  body.sum = math_lib.sum(body.a, body.b)
  req.setBody(body)
end
function tests()
  local want = { a = 1, b = 2, sum = 3 }
  test("should return json", function() expect(res.getBody()).to.eql(want) end)
  test("should return json", function() expect(res.getBody()).to.eql(want) end)
  test("should return json", function() expect(res.getBody()).to.eql(want) end)
end
