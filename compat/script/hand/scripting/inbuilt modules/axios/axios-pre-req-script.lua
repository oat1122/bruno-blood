-- Use the nested JSON POST response as the outgoing request body.
function pre_request()
  local url = "https://testbench-sanity.usebruno.com/api/echo/json"
  local reply = bru.sendRequest({url=url,method="POST",data={hello="bruno"}})
  req.setHeader("Content-Type","application/json")
  req.setBody(reply.data)
  req.setMethod("POST")
  req.setUrl(url)
end
function tests()
  test("req.getBody()",function() expect(res.getBody()).to.eql({hello="bruno"}) end)
end
