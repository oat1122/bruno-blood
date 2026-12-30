-- Gate the collection test on runtime flags, then clear both with JSON null.
function pre_request()
  if bru.getVar("should-test-collection-scripts") == true then
    bru.setVar("collection-var-set-by-collection-script", "collection-var-value-set-by-collection-script")
  end
end

function tests()
  local value = bru.getVar("collection-var-set-by-collection-script")
  if bru.getVar("should-test-collection-scripts") == true and value and value ~= null then
    test("collection level test - should get the var that was set by the collection script", function()
      expect(value).to.equal("collection-var-value-set-by-collection-script")
    end)
    bru.setVar("collection-var-set-by-collection-script", null)
    bru.setVar("should-test-collection-scripts", null)
  end
end
