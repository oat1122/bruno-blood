-- Check that missing local modules raise an error and existing ones load cleanly.
function pre_request()
  bru.setVar("invalid_module_error_thrown", false)
  if not pcall(require, "lib/invalid") then
    bru.setVar("invalid_module_error_thrown", true)
  end
  bru.setVar("valid_module_no_error", true)
  if not pcall(require, "lib/math") then
    bru.setVar("valid_module_no_error", false)
  end
end
