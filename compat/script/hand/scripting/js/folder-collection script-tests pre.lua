-- Enable both inherited scripts for the next request.
function pre_request()
  bru.setVar("should-test-collection-scripts", true)
  bru.setVar("should-test-folder-scripts", true)
end
