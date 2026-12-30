-- Replace the JSON body and verify the echo.
function pre_request() req.setBody({bruno="is awesome"}) end
function tests()
  test("req.setBody()",function() expect(res.getBody()).to.eql({bruno="is awesome"}) end)
end
