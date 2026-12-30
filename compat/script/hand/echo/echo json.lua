-- Set foo and check the JSON echo.
function pre_request() bru.setVar("foo","foo-world-2") end
function tests()
  test("should return json",function() expect(res.getBody()).to.eql({hello="bruno"}) end)
end
