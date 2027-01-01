-- Check the response echo of the request JSON.
function tests()
  test("req.getBody()",function() expect(res.getBody()).to.eql({hello="bruno"}) end)
end
