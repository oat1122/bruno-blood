# Task: the runner and tags

Branch `feat/runs`, made from `main`. You are its only writer.
Yours: `apps/desktop/runner/`, `apps/desktop/request/http/{settings,sections,picker}.blood`, and their tests.
Shared files (`apps/desktop/shell/{state,update,view,jobs,route,host,bar,menu}.blood`, `shortcut/command.blood`, `main.blood`, `package.blood`) take only the few lines that connect your part. If the job cannot be done inside this scope, make the smallest change outside it, say so, and go on. Another writer works on other gaps at the same time.

## What is missing
A comparison by reading found these gaps between the original (`$BRUNO`, read only) and ours. Read the original's code for each one first, then ours: if it is there already, say where and skip it. Paths in the rows start as follows: A = `packages/bruno-app/src`, C = `A/components`, E = `packages/bruno-electron/src`, L = `packages/bruno-cli/src`; ours start under `apps/desktop` without `.blood`; W = `pkg/widget`.

| ID | Feature | State | What there is |
|---|---|---|---|
| 05:87 · U18 | Runner UI | part | runner/view and runner/state:127 have selection, filters, delay and stop. No manual drag order or Reset action. Independent of D20 scheduling. · `C/RunnerResults/RunConfigurationPanel/index.jsx:76` | **Loss:** Cannot drag a custom execution order or reset the selection and order.
| 05:59 · U8 | Request settings | part | request/http/settings:5 exposes redirects, encoding and timeout. No per-request tag editor or enable-App toggle. · `C/RequestPane/Settings/index.js:119` | **Loss:** Cannot set request tags or enable App in Settings.
| 05:44 · U7 | HTTP sections | part | request/http/picker:5 and sections:39 show counts, no per-section error marks. App only for existing content or enabled requests. · `C/RequestPane/HttpRequestPane/index.js:113` | **Loss:** Script and test failures have no red dots on their source tabs.

3. Tags of a request cannot be seen or changed in the window, only those of a folder. The runner and the CLI do filter by them · `bruno-app/src/components/RequestPane/Settings/Tags/index.js`, `Settings/index.js:119-124` · `apps/desktop/request/http/settings.blood:5` (`enum Setting` has no tags). `tags` in `apps/desktop`: only folders, `collection/form.blood:106`. Engine: `pkg/collection/format/request.blood:16`, `pkg/runner/plan/order.blood:34` · no row · small (rows X1)
12. In the runner the requests cannot be dragged into another order · `bruno-app/src/components/RunnerResults/RunConfigurationPanel/index.jsx:61,303,381` · `drag`, `move` in `apps/desktop/runner`: nothing. Choosing, tags, delay, filters, run again and the answer are there · no row · middle (rows S16)

## Decided
1. The requests of a run can be dragged (and moved with keys) into another order, remembered for the collection while the app is open, with "as in the files" to go back. The new order is what "one after the other" and the rules about writers go by (`pkg/runner/API.md`).
2. Tags of a request are seen and changed in its settings, with those of the collection offered; "App" can be turned on there.
3. A section whose script or test failed has a red mark until the next send.

For all of it: words on the screen in Thai with "request" and "collection" as they are, the look of `docs/design/README.md`, everything also by keyboard, no frame while nothing changes, nobody's typed text is lost without a word, secrets never on the screen or in a file by themselves. Add rows to `docs/differences.md` for what is different on purpose. Do not build what the rows do not ask for.

## Done when
`tools/blood.sh check --all-errors .`, lint of your files, and `tools/blood.sh test apps/desktop/runner apps/desktop/request/http pkg/runner/plan --skip-tag slow` pass, with a test for each row; files under about 200 lines, one job each. A picture in `docs/design/screens/` (dark and light) for each new page or dialog, and you have looked at it. If you changed `main.blood`, a release build of `apps/desktop` too. Never run the whole suite.
Put several things into one command, compile seldom. `ok listed=… failed=0 refused=0` is the only proof of a pass, not the exit code.
Report: per ID what is done and how a person reaches it, what is left out and why, existing tests whose expectation changed, numbers where something can be slow, last lines of every command, what a reviewer should look at first.
