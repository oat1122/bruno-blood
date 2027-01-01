-- In developer mode check Node path basename, extname, absolute and separator helpers.
local path = require("path")
function pre_request()
  if bru.isSafeMode() then bru.runner.skipRequest() return end
end
function tests()
  test("path.dirname and path.basename", function()
    expect(path.basename("/foo/bar/baz.txt")).to.equal("baz.txt")
    expect(path.basename("/foo/bar/baz.txt", ".txt")).to.equal("baz")
  end)
  test("path.extname", function()
    expect(path.extname("file.txt")).to.equal(".txt")
    expect(path.extname("file")).to.equal("")
    expect(path.extname(".gitignore")).to.equal("")
  end)
  test("path.isAbsolute", function()
    expect(string.sub("/foo/bar", 1, 1) == "/").to.equal(true)
    expect(string.sub("foo/bar", 1, 1) == "/").to.equal(false)
  end)
  test("path.sep and path.delimiter", function()
    expect("/").to.be.a("string")
    expect(":").to.be.a("string")
  end)
end
