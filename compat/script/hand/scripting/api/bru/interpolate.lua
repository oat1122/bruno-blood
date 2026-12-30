-- Interpolate the host and fresh dynamic values in strings and objects.
function tests()
  test("should interpolate envs", function()
    expect(bru.interpolate("url: {{host}}")).to.equal("url: https://testbench-sanity.usebruno.com")
  end)
  test("should interpolate random variables", function()
    local a = bru.interpolate("{{$randomInt}}")
    expect(a).to.Not.equal(bru.interpolate("{{$randomInt}}"))
  end)
  local input = {host="{{host}}", int="{{$randomInt}}", timestamp="{{$timestamp}}"}
  test("should interpolate objects with vars, random vars", function()
    local a,b = bru.interpolate(input), bru.interpolate(input)
    expect(a).to.be.an("object")
    expect(b).to.be.an("object")
    expect(a).to.Not.deep.eql(b)
  end)
end
