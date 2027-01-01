-- Check that a binary response matches base64-decoded bytes.
local base64 = require("base64")
function tests()
  test("response matches the expectation after utf-8 decoding(needs improvement)", function()
    expect(res.getStatus()).to.equal(200)
    local data = base64.decode("+Z1P82iH1wmbILfvnhvjQVbVAktP4TzltpxYD74zNyA=")
    expect(res.body).to.equal(data)
  end)
end
