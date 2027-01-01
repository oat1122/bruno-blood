# script.check

Assertions and the variables a request takes from its answer. Pure: no files, no network, any thread.

```blood
let k = script.check.Known { answer: script.check.answer(head, text, elapsed_ms, url), layers }
let taken = script.check.capture(request.post_vars, mut k)   // changes: Vec<VarChange>, problems: Vec<str>
let results = script.check.run(request.assertions, k, { move text => script.check.Filled { text: fill_in(text) } })
```

- `text` is the body as text, after its charset. It is read as JSON when it is JSON, whatever its content type says.
- `layers` is everything the request could see, from every level: the outside ones, the collection, the environment, the folders and the request.
- `asked` is the request, from `script.api.http.asked(request, context)`. Without it an expression with `req` is `NotRun`.
- `fill` gets one piece of the right side at a time and puts `{{variables}}` in. Say `secret` when it used one, then the result shows the row as it was written.
- Take the variables first, then check: an assertion may use what was just taken. `k` has the changes already.

## What an expression can be

Lists count from 0, as in Bruno: `res.status`, `res.statusText`, `res.headers["x-id"]` in any letter case, `res.body.items[0].id`, `res.body.items.length`, `res.responseTime`, `res.url`, the `res.getStatus()` family, `req.url`, `req.method`, `req.headers`, `req.body`, `req.name`, `req.tags`, `req.pathParams`, `req.timeout` and the getters of `req`, `res("items.id")`, `bru.getVar("x")` and the getters of the other levels, the name of a variable, plain values, and `trim` `toLowerCase` `toUpperCase` `toString` `includes` `startsWith` `endsWith` on what comes out.

Anything else has status `NotRun` with a message, never `Passed`. It needs the script engine.

`bruno_tests.blood` holds what Bruno itself said about 946 combinations.
