# Task: a request before there is a collection

Branch `feat/scratch`, made from `main`. You are its only writer.
Yours: `apps/desktop/scratch/` (new), a few lines in `apps/desktop/{start,shell,catalog}/`, and their tests.
Shared files (`apps/desktop/shell/{state,update,view,jobs,route,host,bar,menu}.blood`, `shortcut/command.blood`, `main.blood`, `package.blood`) take only the few lines that connect your part. If the job cannot be done inside this scope, make the smallest change outside it, say so, and go on. Another writer works on other gaps at the same time.

## What is missing
A comparison by reading found these gaps between the original (`$BRUNO`, read only) and ours. Read the original's code for each one first, then ours: if it is there already, say where and skip it. Paths in the rows start as follows: A = `packages/bruno-app/src`, C = `A/components`, E = `packages/bruno-electron/src`, L = `packages/bruno-cli/src`; ours start under `apps/desktop` without `.blood`; W = `pkg/widget`.

| ID | Feature | State | What there is |
|---|---|---|---|
| 04:67 · U07 | Untitled requests | missing | shell/menu creates under a collection. Cannot try a scratch request before choosing where to save it. · `C/StartPage/index.js:24` | **Loss:** Cannot send a scratch request before creating or opening a collection.
| 06:58 · P8 | Transient storage | missing | workspace/state and shell/route have no per-process scratch requests or cleanup. No unsaved staging area for work outside collections. · `E/services/transient/index.js:26` | **Loss:** Cannot send a scratch request before creating or opening a collection.
| 06:47 · P5 | First-run sample | missing | main:635 uses Catalog.Disk. The catalog/sample fixture is wired through catalog/fake:6 only. No first-run sample. · `E/app/onboarding.js:24` | **Loss:** A new user gets no ready-to-send sample collection.

## Decided
1. "New request" on the start page and ⌘T anywhere open a tab that can be edited and sent at once (HTTP, GraphQL, WebSocket, gRPC), without a file that the person has to think about. It works without a collection, and beside an open one it uses the variables of the open environment. A cURL command pasted into the address becomes such a request.
2. ⌘S asks for the collection and folder (or a new collection) and moves it there, with its scripts and examples. The tab stays the same tab.
3. What is not saved survives a crash or a restart: it lies in the app's own folder, readable by this person only, and is thrown away when the tab is closed on purpose. Secrets go the way they always go.
4. The start page offers one small collection to try things with: it is written only on a click, into a folder that the person chooses, and its requests point at an address that the person can change. The app sends nothing by itself.

For all of it: words on the screen in Thai with "request" and "collection" as they are, the look of `docs/design/README.md`, everything also by keyboard, no frame while nothing changes, nobody's typed text is lost without a word, secrets never on the screen or in a file by themselves. Add rows to `docs/differences.md` for what is different on purpose. Do not build what the rows do not ask for.

## Done when
`tools/blood.sh check --all-errors .`, lint of your files, and `tools/blood.sh test apps/desktop/scratch apps/desktop/start apps/desktop/shell --skip-tag slow` pass, with a test for each row; files under about 200 lines, one job each. A picture in `docs/design/screens/` (dark and light) for each new page or dialog, and you have looked at it. If you changed `main.blood`, a release build of `apps/desktop` too. Never run the whole suite.
Put several things into one command, compile seldom. `ok listed=… failed=0 refused=0` is the only proof of a pass, not the exit code.
Report: per ID what is done and how a person reaches it, what is left out and why, existing tests whose expectation changed, numbers where something can be slow, last lines of every command, what a reviewer should look at first.
