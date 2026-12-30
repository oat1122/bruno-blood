-- Fill multipart fields with a string and serialized JSON.
function pre_request()
  bru.setVar("form-data-key","form-data-value")
  bru.setVar("form-data-stringified-object",json.encode({foo=123}))
end
