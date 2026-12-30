-- Wait one second before appending to the timer's variable.
function pre_request()
  bru.setVar("test-js-set-timeout", "")
  bru.sleep(1000)
  bru.setVar("test-js-set-timeout", "bruno")
  bru.setVar("test-js-set-timeout", bru.getVar("test-js-set-timeout") .. "-is-awesome")
end

function tests()
  test("setTimeout()", function() expect(bru.getVar("test-js-set-timeout")).to.eql("bruno-is-awesome") end)
end
