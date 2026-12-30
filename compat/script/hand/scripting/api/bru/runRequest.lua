-- Run ping once per phase and verify the three saved replies.
local function ping(n)
  local r = bru.runRequest("ping")
  bru.setVar("runRequest-ping-res-" .. n, {data=r.data,statusText=r.statusText,status=r.status})
end
function pre_request()
  for i=1,3 do bru.setVar("runRequest-ping-res-" .. i,null) end
  ping(1)
end
function post_response() ping(2) end
function tests()
  ping(3)
  for i,phase in ipairs({"pre-request","post-response","tests"}) do
    test("should run request and return valid response in " .. phase .. " script", function()
      expect(bru.getVar("runRequest-ping-res-" .. i)).to.eql({data="pong",statusText="OK",status=200})
    end)
  end
end
