# Task: what the scripts of Bruno's test collections found

Branch `fix/found`, made from `main`. You are its only writer.
Read first: `compat/script/README.md` (the findings, each with file and cause), `pkg/script/API.md`, `pkg/runner/API.md`, `docs/differences.md`, `.claude/rules/blood.md`. `tools/script.sh` repeats the comparison.
The original is `$BRUNO/packages/{bruno-js,bruno-cli,bruno-electron}` (read only). Look there before you decide what a call has to do, and give file and line in your report. A difference that `docs/differences.md` names on purpose stays, unless this sheet says otherwise.

## Fix
1. `req.setBody(table)` for a form body. The original keeps the value and writes it with `qs.stringify(..., { arrayFormat: 'repeat' })` right before sending when the content type is form-urlencoded (`bruno-cli/src/runner/run-single-request.js:540-560`, also for a type that the script set by a header). Ours refuses the table. Lua by hand must be able to give a table as well: a list of `{name=…, value=…}` and a plain table. Say what a table does for the other body types and keep what is right today.
2. `bru.cookies` lists: an empty list is a list for scripts and for `expect` (length 0, equal to `[]`), after `clear`, `deleteCookies` and `clearScope`, in both kinds of scripts. Look for other places in `pkg/script/api/` where an empty table loses that it is a list (one helper for all, if there is none).
3. `bru.runRequest` of a request that calls `stopExecution` in its script before sending: it is sent and gives its answer (Bruno's `ping.bru` is tested that way). Outside of `runRequest` the documented difference stays: the run ends at once and that request is not sent.
4. `req.headerList`: entries that are switched off are in it, as `scripting/api/req/headerList/disabled-headers.bru` expects, and never go on the wire. An override by the request counts once.
5. `req.getTags()`: the request's own tags first, then those of the folders from near to far, each once, in the order that `dedupes-tag-shared-with-folder.bru` expects. Check that the choice of requests by tag in a run does not depend on the order.
6. `res.setBody` with undefined in a list and at the root: what a turned script reads afterwards is undefined as in the original, as far as the values of our VM can say it (`jsHost` has undefined). If that cannot be done without changing what plain Lua sees, say so and leave it.
7. Names of headers: `req.getHeader("content-type")` after `req.setHeaders({["content-type"]=…})` finds it, whatever case the wire uses. Exact name first, then without case. The same for `res.getHeader`, `deleteHeader`, `setHeader` (which replaces the header of another case instead of adding a second one). Check what the original does with two headers that differ only in case.
8. Assertions on `req.*`: 15 checks of `scripting/js/data types - request vars.bru` say that `req.body.*` cannot be checked yet. Make `req.*` in the Assert tab and in the vars after the response work like in the original (`packages/bruno-js/src/runtime/{assert,vars}-runtime.js` and what the context has), with no secret in the text of a result that was not there before.
9. Then run the whole comparison again. Expected: 159 of 159 the same, and of the 16 shared failures only those that come from the loopback server, from safe mode and from the XML fixture. Put the new counts into `compat/script/README.md`, each remaining one with its reason. `tools/script.sh` has to end with 0 when nothing differs.

## Who else is at work
`feat/libs` writes in `pkg/script/{api/libs,schema,expect}/` and `pkg/runner/pipeline/{play,outside}.blood`; `feat/after` in `pkg/runner/{plan,batch}/`; `feat/devtools` changes a few lines in `pkg/runner/pipeline/` (events) and `apps/desktop/{devtools,runner,session}/`; `feat/varcard` in `pkg/widget/editor/` and the variables of the window. Leave these files alone; if a fix needs one of them, make the smallest edit and name it.

## Rules
- A failing test first for each number, in the package where the cause is. No change of an existing expectation without saying which and why.
- The converter has to keep turning the same scripts to the same results: run the tests of `pkg/convert/js`, `pkg/script`, `pkg/runner/pipeline` with `--skip-tag slow` at the end. A small script may not get slower: 2.71–4.30 µs for a VM clone with a small script (`docs/speed.md`).
- A script that is not trusted learns nothing new: hidden values stay hidden in `req.*`, in assertions and in header lists.
- Rows for `docs/differences.md` at the end of the file, tagged D18.

Report: each number with cause, fix, test and the line in the original; counts before and after; what is not done.
