-- In developer mode check JSON formatting, replacers, revivers and round trips.
function pre_request()
  if bru.isSafeMode() then bru.runner.skipRequest() return end
end
function tests()
  local J = require("js").JSON
  test("JSON.stringify", function()
    expect(J.stringify({a=1})).to.equal('{"a":1}')
    expect(J.stringify({1,2,3})).to.equal('[1,2,3]')
    expect(J.stringify("hello")).to.equal('"hello"')
    expect(J.stringify(null)).to.equal("null")
  end)
  test("JSON.stringify with replacer", function()
    local obj = {a=1,b=2,c=3}
    expect(J.stringify(obj,{"a","c"})).to.equal('{"a":1,"c":3}')
    expect(J.stringify(obj,function(k,v) if k~="b" then return v end end)).to.equal('{"a":1,"c":3}')
  end)
  test("JSON.stringify with space", function() expect(J.stringify({a=1},null,2)).to.equal('{\n  "a": 1\n}') end)
  test("JSON.parse", function()
    expect(J.parse('{"a":1}')).to.deep.equal({a=1})
    expect(J.parse('[1,2,3]')).to.deep.equal({1,2,3})
    expect(J.parse('"hello"')).to.equal("hello")
    expect(J.parse("null")).to.equal(null)
  end)
  test("JSON.parse with reviver", function()
    local obj = J.parse('{"a":1,"b":2}',function(k,v) return type(v)=="number" and v*2 or v end)
    expect(obj).to.deep.equal({a=2,b=4})
  end)
  test("JSON roundtrip with complex object", function()
    local obj = {string="hello",number=42,float=3.14,boolean=true,null=null,array={1,2,3},nested={a={b={c="deep"}}}}
    expect(J.parse(J.stringify(obj))).to.deep.equal(obj)
  end)
  test("JSON.stringify handles special values", function()
    expect(J.stringify({a=nil})).to.equal("{}")
    expect(J.stringify({require("js").undef})).to.equal("[null]")
    expect(J.stringify({a=0/0})).to.equal('{"a":null}')
    expect(J.stringify({a=1/0})).to.equal('{"a":null}')
  end)
end
