# Review D18: nine differences between scripts and Bruno, fixed

Worktree: branch `feat/foundr`, detached at the head of `fix/found`. Look at `git log -p feat/app..HEAD` as it was made: `7bfec432`, `a85d357c`, `85df5c7c` and what follows.
The sheet of the author is `docs/tasks/done/found.md`; the comparison is in `compat/script/`.

Look hardest at:
1. `pkg/script/api/http/form.blood` against `packages/bruno-common/src/utils/form-data.ts:15` and `bruno-cli/src/runner/run-single-request.js:540-560` of the original: nested tables, lists, numbers, nil, a name that is there twice, text that is not ASCII, file rows.
2. `asked.blood` in `script/check`, `script/api/http` and `runner/pipeline`: `req.*` in assertions and in variables after the response, in one send, in a run of a folder, in a run with several at a time, when the send is repeated after 401. It must be what was sent, not what stands in the file. A secret must read as `<hidden>` on every path until the collection is trusted.
3. Headers: names in another case, two rows of one name, a row that is switched off, a script that removes and sets again; compare with what goes over the wire on localhost.
4. `stopExecution` inside `runRequest`, two levels deep, and with `stopExecution` in the outer script as well.
5. Undefined against null: `res.setBody` with nested lists, then read in the next script and in an assertion.
6. Speed: the scripts of `tools/script.sh` or your own loop of 1,000 sends with a script, before and after, in release, alone in the queue for at most 3 minutes.
