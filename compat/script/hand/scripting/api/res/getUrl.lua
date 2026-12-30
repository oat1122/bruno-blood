-- Compare the final ping URL via both accessors.
function tests()
  local url = "https://testbench-sanity.usebruno.com/ping"
  test("res.url",function() expect(res.url).to.equal(url) end)
  test("res.getUrl()",function() expect(res.getUrl()).to.equal(url) end)
end
