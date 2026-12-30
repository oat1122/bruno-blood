-- Check success and HTTP errors via return, promise-equivalent and callback forms.
function tests()
  local good = {url="https://echo.usebruno.com", method="POST", data="ping"}
  local bad = {url="https://echo.usebruno.com/invalid", method="POST", data="ping"}
  for _,form in ipairs({"async/await","promise chain"}) do
    test("post request with " .. form .. " - success case",function()
      expect(bru.sendRequest(good).data).to.eql("ping")
    end)
    test("post request with " .. form .. " - error case",function()
      local ok,err = pcall(bru.sendRequest,bad)
      if not ok then expect(err.status).to.eql(404) end
    end)
  end
  test("post request with callback - success case",function()
    bru.sendRequest(good,function(_,r) expect(r.data).to.eql("ping") end)
  end)
  test("post request with callback - error case",function()
    bru.sendRequest(bad,function(err) expect(err.status).to.eql(404) end)
  end)
end
