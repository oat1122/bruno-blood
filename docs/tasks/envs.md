# Task: environments: export, colours, .env files

Branch `feat/envs`, made from `main`. You are its only writer.
Yours: `apps/desktop/environment/`, `apps/desktop/shell/environments.blood`, `apps/desktop/catalog/` for reading and writing them, `pkg/collection/edit/` and `pkg/collection/exchange/` for the export, and their tests.
Shared files (`apps/desktop/shell/{state,update,view,jobs,route,host,bar,menu}.blood`, `shortcut/command.blood`, `main.blood`, `package.blood`) take only the few lines that connect your part. If the job cannot be done inside this scope, make the smallest change outside it, say so, and go on. Another writer works on other gaps at the same time.

## What is missing
A comparison by reading found these gaps between the original (`$BRUNO`, read only) and ours. Read the original's code for each one first, then ours: if it is there already, say where and skip it. Paths in the rows start as follows: A = `packages/bruno-app/src`, C = `A/components`, E = `packages/bruno-electron/src`, L = `packages/bruno-cli/src`; ours start under `apps/desktop` without `.blood`; W = `pkg/widget`.

| ID | Feature | State | What there is |
|---|---|---|---|
| 04:77 · U11 | Collection and global environments | part | shell/menu → environment/update supports switch, copy, import and extends. No list search, color picker, multi-delete or standalone export. D316/419. · `C/Environments/EnvironmentSettings/index.js:45` | **Loss:** No standalone environment export, color picker, list search or bulk delete.
| 06:53 · P6 | Environment services | part | shell/environments → catalog/environments stores both levels with inheritance and secrets. No standalone environment export or color action. shell/workspace_tests:36. · `E/ipc/collection.js:1035` | **Loss:** No standalone environment export, color picker, list search or bulk delete.
| 04:79 · U11 | Dotenv editor | part | catalog/disk:180 reads .env for sends. No create, edit, raw and table switch or delete screen for these files. D419. · `C/Environments/DotEnvFileEditor/index.js:12` | **Loss:** Must edit collection and workspace dotenv files outside the app.
| 04:78 · U11 | Typed environment rows | part | environment/view → variables/rows uses one table with Secret as a type. Cannot save variables and secrets separately. · `C/EnvironmentVariablesTable/index.js:52` | **Loss:** Cannot save secret rows separately from ordinary variables.

7. An environment cannot be exported by itself. Import works · `bruno-electron/src/ipc/collection.js:1035`, `bruno-app/src/components/Environments/Common/ExportEnvironmentModal/index.js` · `export` in `apps/desktop/environment` and `apps/desktop/shell/environments.blood`: import only. `exchange/state.blood` (`enum Outlet`): Postman, Openapi · row 419 names it for Bruno but does not say that ours has none · middle (rows I13)
8. The colour of an environment is kept in the file, but never shown and cannot be set. People use it to see that they are on production · `bruno-electron/src/ipc/collection.js:1013`, `ipc/global-environments.js:271`, `bruno-app/src/components/Environments/EnvironmentSelector/index.js:33,50,74` · `color` in `apps/desktop/environment` and `apps/desktop/shell`: nothing. Kept by `pkg/collection/format/collection.blood:97` · no row · small (rows X2)

## Decided
1. The list has a search, several can be ticked and deleted with one question, an environment has a colour (the file keeps it already) that is seen in the bar at the top and in the list, chosen from the colours of the theme and red for "careful".
2. One or several environments go out as a file: ours, Bruno's JSON and Postman's. Secrets are named with an empty value, and the page says so before.
3. The `.env` files of the collection and of the workspace are read, made, changed and deleted on the same page, as a table and as text. Comments, order and quoting of what is not touched stay as they are byte for byte. Values are masked until they are asked for. The file is written whole or not at all, and a change from outside is not overwritten. If `.gitignore` does not cover it, one line says so.
4. Secret rows are saved with the others: one table, one save. Write that into differences.

For all of it: words on the screen in Thai with "request" and "collection" as they are, the look of `docs/design/README.md`, everything also by keyboard, no frame while nothing changes, nobody's typed text is lost without a word, secrets never on the screen or in a file by themselves. Add rows to `docs/differences.md` for what is different on purpose. Do not build what the rows do not ask for.

## Done when
`tools/blood.sh check --all-errors .`, lint of your files, and `tools/blood.sh test apps/desktop/environment apps/desktop/catalog pkg/collection/edit pkg/collection/exchange --skip-tag slow` pass, with a test for each row; files under about 200 lines, one job each. A picture in `docs/design/screens/` (dark and light) for each new page or dialog, and you have looked at it. If you changed `main.blood`, a release build of `apps/desktop` too. Never run the whole suite.
Put several things into one command, compile seldom. `ok listed=… failed=0 refused=0` is the only proof of a pass, not the exit code.
Report: per ID what is done and how a person reaches it, what is left out and why, existing tests whose expectation changed, numbers where something can be slow, last lines of every command, what a reviewer should look at first.
