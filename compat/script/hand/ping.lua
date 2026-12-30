-- Stop execution from the nested ping request.
function pre_request()
  bru.runner.stopExecution()
end
