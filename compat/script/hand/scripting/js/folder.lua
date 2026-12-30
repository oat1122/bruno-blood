-- Check the folder script's runtime variable when enabled and reset the flags.
function pre_request()
  if bru.getVar("should-test-folder-scripts") == true then
    bru.setVar("folder-var-set-by-folder-script", "folder-var-value-set-by-folder-script")
  end
end

function tests()
  local value = bru.getVar("folder-var-set-by-folder-script")
  if bru.getVar("should-test-folder-scripts") == true and value and value ~= null then
    test("folder level test - should get the var that was set by the folder script", function()
      expect(value).to.equal("folder-var-value-set-by-folder-script")
    end)
    bru.setVar("folder-var-set-by-folder-script", null)
    bru.setVar("should-test-folder-scripts", null)
  end
end
