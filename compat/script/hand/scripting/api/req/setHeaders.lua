-- Set two headers together.
function pre_request()
  req.setHeaders({["content-type"]="application/text",["transaction-id"]="foobar"})
end
function tests()
  test("req.setHeaders()",function()
    local h = req.getHeaders()
    expect(h["content-type"]).to.equal("application/text")
    expect(h["transaction-id"]).to.equal("foobar")
  end)
end
