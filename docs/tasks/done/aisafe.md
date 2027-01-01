# Task X16: what the assistant may see, and the tools it may call

Branch `feat/ai-safe`, made from `main`. You are its only writer. 
Write in `pkg/ai/redact/` (`ai.redact`) and `pkg/ai/tools/` (`ai.tools`). The package `pkg/ai` exists already; X11 (`pkg/ai/provider/`) is written beside you by somebody else: do not touch it. Rows at the end of `docs/differences.md` tagged X16.

Read first: `docs/survey/06-app-services.md` 3.7, `docs/survey/05-ui-request-response.md` 3.8, `pkg/request/API.md` (`Veil`: what hides secrets in answers), `pkg/runner/pipeline/blind.blood`, `pkg/script/API.md` (Lua, not JavaScript), `pkg/model/`.
Reference, read only: `$BRUNO/packages/bruno-electron/src/ipc/ai/{context,chat,chat-prompts,script-prompts,autocomplete,autocomplete-prompts}.js` and all their specs.

## Must
1. `ai.redact`: turns a request, its variables, scripts, docs and the last answer into a `Cleared` text (`pkg/ai/redact/cleared.blood`, only this namespace makes one). Rules of the original as the floor: names that look secret, answers only as shape and types (3 items, 30 keys, 6 levels), 8,000 characters of raw body, custom names, `secret` variables never. On top, which the original does not have: every value the Keychain holds for this collection and every value learned from an answer is searched for in all that goes out, in the ways `Veil` knows (plain, Base64, percent, JSON escapes), also in what the person typed into the chat, in scripts, docs, names of files and addresses with a password in them.
2. The person can see exactly what would go out, before it does: the `Cleared` text can be shown, and says what was taken out and why (counts per reason, never the value).
3. `ai.tools`: read_content, write_content, read_response, search_variables, list_requests, search_requests with JSON schemas, and `run(call, view)` that answers with `Cleared` text. `write_content` writes nothing: it gives a proposal with the text before and after for the person to accept. At most 8 rounds per question. A tool call with a wrong name, broken JSON, a huge argument, or a section that does not exist gives the model a short answer it can use, and never a crash.
4. Text from answers, docs, scripts and names is data: it stands apart from our own words in what is sent (say how), and nothing in it can call a tool or widen what the tools show. There is no tool that sends a request, reads a file, or reaches another collection.
5. System texts for Lua: pre-request, post-response, tests, docs, app, with the API of `pkg/script/API.md` in a short form that a test compares with the real list of names, so it cannot grow old unseen. Small enough: say how many characters.
6. Completion while typing (`autocomplete.js`): what is sent (before and after the caret, limits), when not (fewer than 3 letters), cache of 100 answers for 5 minutes, one at a time.

## Done when
`check --all-errors`, lint of your files, all cases of `context.spec.js`, `autocomplete-prompts.spec.js` and `script-prompts.spec.js` that make sense for Lua, with the rest listed and why; property tests: 20,000 random requests with random secrets of 8 to 64 letters, none in what goes out; measured: redaction of a request with 500 variables and an answer of 5 MB. README with the API for the page (X12).
Files under ~200 lines, one job each. Never run the whole suite.
Report: API with signatures, numbers, last lines of every command, what is not done.
