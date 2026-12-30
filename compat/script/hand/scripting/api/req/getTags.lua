-- Preserve all three request tags through a runtime variable.
function pre_request() bru.setVar("request-tags",req.getTags()) end
function tests()
  test("req.getTags() should return array of tags",function()
    local tags = bru.getVar("request-tags")
    expect(tags).to.be.an("array")
    for _,tag in ipairs({"api","test","tags"}) do expect(tags).to.include(tag) end
    expect(#tags).to.be.equal(3)
  end)
end
