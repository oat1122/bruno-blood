-- Seed the runner state before the skipped request.
function pre_request() bru.setVar("bru-runner-req",1) end
function post_response() bru.setVar("bru.runner.skipRequest",true) end
