-- Encrypt and decrypt a message with AES-256-CBC.
local aes = require("aes")
function tests()
  test("crypto message", function()
    local ciphertext = aes.encrypt("my message", "secret key 123")
    local original = aes.decrypt(ciphertext, "secret key 123")
    expect(original).to.eql("my message")
  end)
end
