-- Add two names without overwriting bruno.
function pre_request()
  req.headerList.populate({{key="bruno",value="overwritten"},{key="x-new-one",value="one"},{key="x-new-two",value="two"}})
end
function tests()
  test("req.headerList.populate(items) - adds new headers, skips existing keys", function()
    expect(req.getHeader("bruno")).to.equal("is-awesome")
    expect(req.getHeader("della")).to.equal("is-beautiful")
    for _,v in ipairs({"one","two"}) do
      expect(req.getHeader("x-new-" .. v)).to.equal(v)
      expect(req.headerList.has("x-new-" .. v)).to.be.True()
    end
  end)
end
