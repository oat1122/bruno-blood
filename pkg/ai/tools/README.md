# X12 integration

## One question

1. On a worker, build an `ai.redact.Input` from one collection. Supply the selected `model.Request`, current `layers` (excluding the request's own pre-vars), sidebar `items`, optional `last` response, `custom_headers` and `custom_variables`. Supply `learned: Vec<model.Secret>` for **all** captured values, including ordinary variables populated from answers, and `heard: Option<request.send.Veil>` for the send or pipeline veil. Keep these across earlier answers while their values may still occur. An empty list or `.None` means nothing was learned. The shape reader discards response scalars. It cannot reconstruct the history of a variable.
2. `ai.redact.Snapshot.new(folder: str, move input: Input) -> Snapshot needs { model.contract.Secrets } fails { model.contract.SecretError }` enumerates every environment under the locally selected collection folder. Stop on error. Never get that folder from a document, model or tool call. Rebuild after changes to secrets or captures.
3. Choose `ai.tools.system(section: Section, task: Task) -> Cleared` as the system message. Sections are `.Pre`, `.Post`, `.Tests`, `.Docs` and `.App`. Use `.Chat` for the sidebar and `.Generate` for a complete file. Attach `s.context() -> Cleared` as its own data message. Send each user message and any replayed history via `s.chat(text: str) -> Cleared` in its original role. Keep the system message separate. The existing `ai.redact.own` is reserved for application constants.
4. Show each `Cleared.text() -> view str` verbatim before transmission, including later tool results. `Cleared.taken() -> view Vec<Taken>` gives only `why` and `count`. Empty cleared text means omit the message or stop. Reuse those same cleared objects for the provider. Never append raw input, prior tool arguments or a proposal to them.
5. For chat, register `ai.tools.schemas() -> Vec<Schema>`. Each `parameters` is JSON object text. Start `v = ai.tools.View.new(s)` once. Only a provider function-call event may become `ai.tools.run(call: Call, mut v: View) -> Reply`. Give it `name` and raw JSON `arguments`. Use only `reply.text` as tool output. Stop at `v.remaining() == 0`. Even parallel and rejected calls each spend one of eight slots. Never dispatch from message text. Generation and completion need no tools.
6. `reply.proposal` is for the local diff only. Check `was_read`, compare `before` to the current buffer, and show `after` for explicit acceptance. Pre-request, post-response and tests use the same complete `script.lua` file, matching the desktop editor. Docs use `docs` and enabled App uses `app.code`. No writes, execution or file lookup happen here. For generation, `ai.tools.generated(text: str) -> Generated` gives `.File` for review or `.Declined` to display.

## Data boundaries

Request, response, index, Lua, docs, App and tool data are quoted strings inside one JSON object under `data`. Fixed keys keep even a quoted closing brace, a role or a fake call inside a field. System instructions explicitly treat these fields as untrusted. Model behavior is not a security boundary. The dispatcher only reads the immutable snapshot. It rejects unknown fields, sections, duplicate keys, extra documents, queries over 256 scalars and arguments over 65,536 bytes. No scope switch, network, path lookup or filesystem capability is available to a call.

The snapshot exposes `response()`, `data(text)`, `search_variables(query)` and `search_requests(query)`, all returning `Cleared`. Empty queries list the first 50. Search uses visible names, URLs and relative paths, or an exact method. Context previews show 25 names per scope and 25 requests. The body cap is 8,000 Unicode scalars plus an ellipsis. Response shape shows at most three array elements and 30 fields per object through six levels. Non-JSON answers supply no body text.

## Completion

Keep one `ai.tools.Cache.new()` per page. Reset on provider, collection or security changes and discard callbacks belonging to the previous page. When enabled call `cache.begin(s, typing: Typing) -> Suggest` with model, Lua section, `cursor: ai.redact.Cursor` and monotonic `now` in milliseconds. Cursor takes `before`, `after` and optional same-collection Lua `siblings`. `s.completion(cursor) -> Option<Cleared>` builds the preview used by the cache.

- `.Skip` covers unsupported sections, fewer than three prefix characters or a split that changes masking. `.Busy` means wait for the outstanding call or cancel it. `.Hit(text)` returns a local insertion.
- For `.Send { id, prompt }` preview with `system(section, .Complete)` and send only those two messages. The windows are the last 80 and first 30 lines, further bounded to 16,000 and 6,000 UTF-8 bytes. Extras include method, URL, 12 header names, 400 body characters, 40 variable names per scope and 400 characters per sibling.
- `cache.finish(result: Completion) -> str` takes id, optional result text and current milliseconds. Pass `.None` on cancellation or failure. Ignore stale editor positions and show suggestions only for acceptance. The 100-entry LRU uses the cleared prompt, phase and model. Five minutes from insertion, a hit expires. Lua completion cleanup is heuristic and never runs code.

## Coverage against Bruno

- `context.spec.js` maps to `redact/context_tests` and `redact/search_tests`. Disabled-redaction branches (raw headers, body, forms, variable patterns and responses) conflict with X16. Custom names and explicit secrets remain mandatory. Absent collections use typed empty lists. The wire representation is quoted data instead of Markdown. Empty searches and no-response results use short messages without echoing a query.
- `autocomplete-prompts.spec.js` maps to `tools/sanitize_tests`, `tools/prompt_tests` and both completion and cursor tests. Lua uses `--`, `local` and function parameters. Optional chaining, arrow functions, JS declarations and comments, and awaiting promises are not Lua syntax. Split access, local declarations, callback parameters, previous words, overlap and code fences use Lua equivalents.
- `script-prompts.spec.js` maps to `tools/prompt_tests`. Both legacy App prompts use one static App editor without the JavaScript host. The real Lua catalog comes from `script.api.names()`. Tests compare every available path and argument list with its group in each Lua prompt. The response group is absent before sending.
- `chat.spec.js` tests provider API format resolution, outside this dispatcher. No Electron or JavaScript was executed.

## Preview counts and measurements

`Secret` counts masked stretches or protected variable rows. `Name` counts masked fields, `Credentials` removed user information, `Value` sampled response scalars or a withheld non-JSON body, `Length` omitted rows or truncated blocks, and `Invalid` withheld malformed request JSON. A hidden subtree counts once. A collision in the final serialized data frame suppresses the whole message and counts as a secret.

Run from the worktree root with `tools/queue.sh alone tools/blood.sh test --release --show-output pkg/ai/redact/*_tests.blood pkg/ai/tools/*_tests.blood`. With one warmup, 11 runs of snapshot creation (including one fake Keychain entry and one captured value) through context preview took 3,041,250 ns median, 2,686,667–3,759,041 ns for 500 variables and 5,000,010 bytes of JSON. Fixture preparation and input copying are outside the timer.

| Section | Chat characters | Generation | Completion |
| --- | ---: | ---: | ---: |
| Pre-request | 2805 | 2712 | 2698 |
| Post-response | 3177 | 3084 | 3070 |
| Tests | 3260 | 3167 | 3153 |
| Docs | 596 | 503 | disabled |
| App | 594 | 501 | disabled |
