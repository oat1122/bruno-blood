-- Check total bytes against header plus body.
function post_response() print(res.getSize()) end
function tests()
  test("test total size",function()
    local s = res.getSize()
    expect(s.total).to.equal(s.header+s.body)
  end)
end
