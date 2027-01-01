-- Replace a response with a mixed array. A list of Lua has null where JavaScript has undefined.
function post_response() res.setBody(json.array({"hello",1,null,null,true,{hello="hello from post-res"}})) end
function tests()
  test("res.setBody(array)",function()
    local b = res.getBody()
    expect(#b).to.eql(6)
    expect(b[1]).to.eql("hello")
    expect(b[2]).to.eql(1)
    expect(b[3]).to.be.Null()
    expect(b[4]).to.be.Null()
    expect(b[5]).to.eql(true)
    expect(b[6].hello).to.eql("hello from post-res")
  end)
end
