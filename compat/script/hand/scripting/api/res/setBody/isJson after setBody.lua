-- Check JSON recognition and nested fields after replacement.
function post_response() res.setBody({id=1,name="updated",nested={key="value"}}) end
function tests()
  test("res.body should be json after setBody with object",function()
    local b = res.getBody()
    expect(b).to.be.json()
    expect(b.id).to.eql(1)
    expect(b.name).to.eql("updated")
    expect(b.nested.key).to.eql("value")
  end)
end
