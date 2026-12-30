-- In developer mode check the Node process interface.
function pre_request()
  if bru.isSafeMode() then bru.runner.skipRequest() return end
end
function tests()
  test("process exists with expected properties", function()
    expect(process).to.be.an("object")
    expect(process.version).to.match("^v\\d+\\.\\d+\\.\\d+")
    expect(process.versions).to.have.property("node")
    expect(process.versions).to.have.property("v8")
  end)
  test("process.arch and process.platform", function()
    expect({"x64","arm64","arm","ia32"}).to.include(process.arch)
    expect({"darwin","linux","win32"}).to.include(process.platform)
  end)
  test("process.pid and process.title", function()
    expect(process.pid).to.be.a("number").And.to.be.greaterThan(0)
    expect(process.title).to.be.a("string")
  end)
  test("process.argv is array", function() expect(process.argv).to.be.an("array") end)
  test("process.env is available", function() expect(process.env).to.be.an("object") end)
  test("process.nextTick is available", function() expect(process.nextTick).to.be.a("function") end)
end
