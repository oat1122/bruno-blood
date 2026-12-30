-- In developer mode check UTF-8, UTF-16LE and base64.
function pre_request()
  if bru.isSafeMode() then bru.runner.skipRequest() return end
end
function tests()
  local js = require("js")
  test("TextEncoder", function()
    local v = TextEncoder().encode("hello")
    expect(getmetatable(v)).to.equal(Uint8Array)
    expect(#v).to.equal(5)
    expect(v[1]).to.equal(104)
  end)
  test("TextDecoder", function() expect(TextDecoder("utf-8").decode(Uint8Array({104,101,108,108,111}))).to.equal("hello") end)
  test("TextDecoder with utf-16le", function() expect(TextDecoder("utf-16le").decode(Uint8Array({104,0,105,0}))).to.equal("hi") end)
  test("btoa and atob", function()
    expect(js.btoa("hello bruno")).to.equal("aGVsbG8gYnJ1bm8=")
    expect(js.atob("aGVsbG8gYnJ1bm8=")).to.equal("hello bruno")
  end)
  test("base64 roundtrip with binary data", function()
    local bytes = js.atob(js.btoa(string.char(0,1,255,254)))
    expect(bytes:byte(1)).to.equal(0)
    expect(bytes:byte(3)).to.equal(255)
  end)
end
