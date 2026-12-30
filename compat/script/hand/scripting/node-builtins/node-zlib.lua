-- In developer mode check compression round trips and levels.
function pre_request()
  if bru.isSafeMode() then bru.runner.skipRequest() return end
end
function tests()
  local z = require("node:zlib")
  local data = string.rep("Hello Bruno! ",100)
  local function roundtrip(encode,decode)
    local packed = encode(data)
    expect(#packed).to.be.lessThan(#data)
    expect(decode(packed)).to.equal(data)
  end
  test("gzip and gunzip", function() roundtrip(z.gzipSync,z.gunzipSync) end)
  test("deflate and inflate", function() roundtrip(z.deflateSync,z.inflateSync) end)
  test("deflateRaw and inflateRaw", function() expect(z.inflateRawSync(z.deflateRawSync(data))).to.equal(data) end)
  test("brotli compression", function() roundtrip(z.brotliCompressSync,z.brotliDecompressSync) end)
  test("compression levels", function() expect(#z.gzipSync(data,{level=9})).to.be.at.most(#z.gzipSync(data,{level=1})) end)
  test("zlib.constants", function() expect(z.constants).to.have.property("Z_BEST_COMPRESSION") end)
end
