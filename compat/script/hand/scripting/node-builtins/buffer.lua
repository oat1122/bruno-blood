-- In developer mode check Buffer encoding, length and concatenation helpers.
local base64 = require("base64")
local hex = require("hex")
function pre_request()
  if bru.isSafeMode() then bru.runner.skipRequest() return end
end
function tests()
  test("Buffer.from and toString", function()
    local buf = "hello bruno"
    expect(buf).to.equal("hello bruno")
    expect(base64.encode(buf)).to.equal("aGVsbG8gYnJ1bm8=")
    expect(hex.encode(buf)).to.equal("68656c6c6f206272756e6f")
    expect(#buf).to.equal(11)
  end)
  test("Buffer.from with base64 and hex", function()
    expect(base64.decode("aGVsbG8=")).to.equal("hello")
    expect(hex.decode("68656c6c6f")).to.equal("hello")
  end)
  test("Buffer.concat", function()
    expect("hello " .. "world").to.equal("hello world")
  end)
end
