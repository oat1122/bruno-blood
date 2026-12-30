-- Send a GET by URL alone.
function tests()
  test("send request with a get url string",function()
    expect(bru.sendRequest("https://testbench-sanity.usebruno.com/ping").data).to.eql("pong")
  end)
end
