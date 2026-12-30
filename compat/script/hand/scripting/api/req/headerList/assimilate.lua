-- Merge without discarding existing headers.
function pre_request() req.headerList.assimilate({{key="x-merged",value="merged-value"}}) end
function tests()
  test("req.headerList.assimilate(source) - merges without removing existing", function()
    expect(req.getHeader("bruno")).to.equal("is-awesome")
    expect(req.getHeader("x-merged")).to.equal("merged-value")
  end)
end
