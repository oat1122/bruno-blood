-- Deduplicate inherited tags with request tags first.
function tests()
  test("own tags come first and a tag repeated from a folder above appears once",function()
    local tags = {"nested","own-tag","req-api","deep"}
    expect(req.getTags()).to.eql(tags)
    expect(req.tags).to.eql(tags)
  end)
end
