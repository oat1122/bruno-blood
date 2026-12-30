-- Skip before sending so the post-response assignment cannot run.
function pre_request() bru.runner.skipRequest() end
function post_response() bru.setVar("bru.runner.skipRequest",false) end
