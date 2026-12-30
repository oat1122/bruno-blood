-- Round trip a typed request through runtime storage, including null and a missing field.
function pre_request()
  local body = req.getBody()
  body.undefined = nil
  bru.setVar("dataTypeVarTest", body)
end

function tests()
  test("data types check via bru var", function()
    local v = bru.getVar("dataTypeVarTest")
    v.undefined = nil
    expect(v).to.eql({
      boolean=false, number=1, string="bruno", array={1,2,3,4,5},
      object={hello="bruno"}, null=null, undefined=nil
    })
  end)
end
