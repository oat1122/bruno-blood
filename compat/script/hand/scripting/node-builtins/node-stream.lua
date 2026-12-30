-- In developer mode check stream constructors and methods.
function pre_request()
  if bru.isSafeMode() then bru.runner.skipRequest() return end
end
function tests()
  local s = require("node:stream")
  local function methods(obj,a,b)
    expect(obj).to.be.an("object")
    expect(obj[a]).to.be.a("function")
    expect(obj[b]).to.be.a("function")
  end
  test("stream module exports", function()
    for _,k in ipairs({"Readable","Writable","Transform","Duplex","pipeline"}) do expect(s[k]).to.be.a("function") end
  end)
  test("Readable.from creates readable stream", function() methods(s.Readable.from({"hello"," ","bruno"}),"read","on") end)
  test("Writable stream can be created", function()
    local chunks = {}
    methods(s.Writable({write=function(chunk,enc,cb) table.insert(chunks,chunk) cb() end}),"write","end")
  end)
  test("Transform stream can be created", function() methods(s.Transform({transform=function(chunk,enc,cb) cb(null,tostring(chunk):upper()) end}),"write","read") end)
  test("Duplex stream can be created", function() methods(s.Duplex({read=function() end,write=function(chunk,enc,cb) cb() end}),"read","write") end)
  test("pipeline is a function", function() expect(s.pipeline).to.be.a("function") end)
end
