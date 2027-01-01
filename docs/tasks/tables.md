# Task: the tables, fields and files of a request

Branch `feat/tables`, made from `main`. You are its only writer.
Yours: `pkg/widget/table/`, `pkg/widget/input/`, `apps/desktop/request/http/{grid,rows,picker,inherited,variables}.blood`, `apps/desktop/request/auth/view.blood` and their tests.
Shared files (`apps/desktop/shell/{state,update,view,jobs,route,host,bar,menu}.blood`, `shortcut/command.blood`, `main.blood`, `package.blood`) take only the few lines that connect your part. If the job cannot be done inside this scope, make the smallest change outside it, say so, and go on. Another writer works on other gaps at the same time.

## What is missing
A comparison by reading found these gaps between the original (`$BRUNO`, read only) and ours. Read the original's code for each one first, then ours: if it is there already, say where and skip it. Paths in the rows start as follows: A = `packages/bruno-app/src`, C = `A/components`, E = `packages/bruno-electron/src`, L = `packages/bruno-cli/src`; ours start under `apps/desktop` without `.blood`; W = `pkg/widget`.

| ID | Feature | State | What there is |
|---|---|---|---|
| 05:45 · U6 | Key/value table | part | request/http/grid → W/table/state and view allow buttons to move rows. No drag, resize, sort or editable description column. · `C/EditableTable/index.js:9` | **Loss:** Cannot resize or sort columns, drag rows or edit row descriptions.
| 05:35 · U5 | Expanded cell editor | part | W/table/view uses a field or whole-table Bulk. No expandable multiline editor for one value. · `C/MultiLineEditor/index.js:23` | **Loss:** Cannot expand a single table value into a multiline editor.
| 05:34 · U5 | Single-line input | part | request/http/address → W/input/field supports names and masking. No general Alt-Enter, newline markers or per-secret eye there. · `C/SingleLineEditor/index.js:76` | **Loss:** Missing alternate Enter, newline markers and general password reveal.
| 05:56 · U10 | Pre and post variables | part | request/http/variables:15 → variables/rows stores values and expressions. No invalid-name message in request rows. · `C/RequestPane/Vars/VarsTable/index.js:65` | **Loss:** No invalid-name feedback next to a request variable.
| 05:48 · U8 | Header helpers | part | request/http/inherited shows upper scopes and settings:86 takes omit names. No runtime row toggles or header and MIME completion. · `C/RequestPane/RequestHeaders/index.js:184` | **Loss:** Cannot autocomplete headers and MIME types or toggle individual runtime header rows.
| 05:49 · U8 | Body mode picker | part | request/http/picker:4 omits SPARQL although editor:14 can read it. Cannot select that mode. · `C/BodyModeSelector/index.js:21` | **Loss:** Can read SPARQL but cannot select it for a new body.
| 05:51 · U8 | Multipart upload | part | request/http/rows:51 joins typed paths with a separator. No multi-file picker, chips, MIME suggestion or automatic relative path on selection. · `C/RequestPane/MultipartFormParams/index.js:11` | **Loss:** Must enter multipart paths by hand. No multi-file browser, chips or relative path conversion.
| 05:52 · U8 | File body | part | request/http/grid:131 and rows:54 allow typed paths and a selected file. No browse control or early missing-file warning. · `C/RequestPane/FileBody/index.js:9` | **Loss:** No file browser or missing-file warning before sending a file body.
| 05:55 · U9 | Sensitive-field warning | missing | request/auth/view masks input. No warning for a literal or non-secret reference and no inline move-to-variable prompt. D431. · `C/SensitiveFieldWarning/index.js:10` | **Loss:** No inline alert when typing a credential or referencing a non-secret variable.

## Decided
1. Rows are dragged by a handle (and still moved with the keys that exist), columns are resized by their edge with a width that stays while the app is open, a click on the head sorts what is seen without changing the order in the file, and says that it is sorted. A description column can be shown; it is in the file format already, check `docs/format.md`.
2. A cell opens a larger editor with several lines (⌥Return and a small button), with the same names, colours and undo as the cell. The cell shows a mark where a line ends.
3. Names of headers and the values that have a fixed set (MIME types, `Accept-Encoding`, `Cache-Control` …) are offered while typing, through `widget.assist`.
4. The headers that the app adds by itself are listed below the table, dimmed, each with its switch (`omit` exists in the format).
5. Files of a multipart part and of a file body are chosen in the panel of macOS, several at once, shown as chips that can be removed, with a path relative to the collection when it lies inside. A file that is not there is said before the send, not after.
6. SPARQL is in the list of body kinds. A variable name that cannot be used says why beside the row.
7. A password, token or key typed as plain text into a field of sign-in gets one quiet line with a button that moves it into a secret variable of the open environment. It never blocks and can be sent away for good.

For all of it: words on the screen in Thai with "request" and "collection" as they are, the look of `docs/design/README.md`, everything also by keyboard, no frame while nothing changes, nobody's typed text is lost without a word, secrets never on the screen or in a file by themselves. Add rows to `docs/differences.md` for what is different on purpose. Do not build what the rows do not ask for.

## Done when
`tools/blood.sh check --all-errors .`, lint of your files, and `tools/blood.sh test pkg/widget apps/desktop/request/http apps/desktop/request/auth --skip-tag slow` and the tests of `apps/desktop/shell` that draw tables pass, with a test for each row; files under about 200 lines, one job each. A picture in `docs/design/screens/` (dark and light) for each new page or dialog, and you have looked at it. If you changed `main.blood`, a release build of `apps/desktop` too. Never run the whole suite.
Put several things into one command, compile seldom. `ok listed=… failed=0 refused=0` is the only proof of a pass, not the exit code.
Report: per ID what is done and how a person reaches it, what is left out and why, existing tests whose expectation changed, numbers where something can be slow, last lines of every command, what a reviewer should look at first.
