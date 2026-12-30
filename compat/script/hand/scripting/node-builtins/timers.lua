-- In developer mode check timer registration, cancellation and microtasks.
function pre_request()
  if bru.isSafeMode() then bru.runner.skipRequest() return end
end
function tests()
  local function timer(start,stop,delay)
    expect(start).to.be.a("function")
    local id = start(function() end,delay)
    expect(id).to.Not.be.Undefined()
    stop(id)
  end
  test("setTimeout exists and is callable", function() timer(setTimeout,clearTimeout,1000) end)
  test("clearTimeout exists and works", function()
    expect(clearTimeout).to.be.a("function")
    local fired = false
    local id = setTimeout(function() fired=true end,0)
    clearTimeout(id)
    expect(fired).to.equal(false)
  end)
  test("setInterval exists and is callable", function() timer(setInterval,clearInterval,1000) end)
  test("clearInterval exists", function() expect(clearInterval).to.be.a("function") end)
  test("setImmediate exists and is callable", function() timer(setImmediate,clearImmediate) end)
  test("clearImmediate exists", function() expect(clearImmediate).to.be.a("function") end)
  test("queueMicrotask exists", function() expect(queueMicrotask).to.be.a("function") end)
end
