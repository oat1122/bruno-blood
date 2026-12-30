-- Read all ancestor tags through both APIs.
function tests()
  test("a request with no tags of its own carries every folder tag above it",function()
    local tags = {"req-api","nested","deep"}
    expect(req.getTags()).to.eql(tags)
    expect(req.tags).to.eql(tags)
  end)
end
