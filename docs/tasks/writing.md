# Task: the editors: brackets, links, the raw file

Branch `feat/writing`, made from `main`. You are its only writer.
Yours: `pkg/widget/editor/`, `pkg/widget/highlight/`, `apps/desktop/request/http/{editor,fault,messages}.blood`, `apps/desktop/shell/text_files.blood` and their tests.
Shared files (`apps/desktop/shell/{state,update,view,jobs,route,host,bar,menu}.blood`, `shortcut/command.blood`, `main.blood`, `package.blood`) take only the few lines that connect your part. If the job cannot be done inside this scope, make the smallest change outside it, say so, and go on. Another writer works on other gaps at the same time.

## What is missing
A comparison by reading found these gaps between the original (`$BRUNO`, read only) and ours. Read the original's code for each one first, then ours: if it is there already, say where and skip it. Paths in the rows start as follows: A = `packages/bruno-app/src`, C = `A/components`, E = `packages/bruno-electron/src`, L = `packages/bruno-cli/src`; ours start under `apps/desktop` without `.blood`; W = `pkg/widget`.

| ID | Feature | State | What there is |
|---|---|---|---|
| 05:31 · U4 | Set selection as variable | missing | W/editor/core/pointer and response/body/state have no selection-to-scope action on request or response text. · `C/SetAsVariablePopover/index.js:18` | **Loss:** Cannot turn selected request or response text into a scoped variable.
| 05:27 · U1 | Per-document view state | part | request/http/messages:41 keeps named message editors. Switching ordinary body, script and docs rebuilds the editor, losing caret, folds and undo. · `C/CodeEditor/state-persistence.js:89` | **Loss:** Switching ordinary editor sections can reset undo, selection, folds and position.
| 05:61 · U8 | Raw request file mode | missing | shell/text_files:4 handles App and module files only. Cannot edit the entire request file as text in the app. · `C/FileEditor/index.js:16` | **Loss:** Cannot switch to the raw request file to edit unsupported fields.
| 05:32 · U4 | Click URLs in editors | missing | W/editor/core/pointer selects text. No Cmd-click external URL or response link to scratch request. Docs links are separate. · `A/utils/codemirror/linkClickHandler.js:16` | **Loss:** Editor links do not open externally or seed a new request.
| 05:21 · U1 | Editor core | part | request/http/editor → W/editor/core/keys and W/editor/core/edit/indent. Selection, wrap and undo work. No automatic bracket pairs or pair matching. · `C/CodeEditor/index.js:82` | **Loss:** Bracket pairs do not close or highlight automatically.
| 05:28 · U4 | Variable colors | part | W/input/field:53 and W/editor/core/tint/names mark templates. Missing distinct URL colon parameters and prompt styling. · `A/utils/common/codemirror.js:19` | **Loss:** URL parameters and prompts lack distinct syntax colors.
| 05:25 · U3 | Lint | part | request/http/fault checks JSON, Lua and queries with clickable diagnostics. No Bruno gutter hover tooltip. · `C/CodeEditor/index.js:26` | **Loss:** No hover explanation on a gutter error marker.
| 05:50 · U8 | Prettify body | part | request/http/fault:165 formats JSON and XML via button. Missing dedicated prettify shortcut in shortcut/command. · `C/RequestPane/RequestBody/RequestBodyMode/index.js:96` | **Loss:** Formatting requires a button instead of the usual shortcut.
| 05:22 · U2 | Language colors | part | request/http/editor:33 and response/body/page select grammars. No JS, shell or SQL mode or client-specific coloring across generated code. · `A/utils/codemirror/setup.js:37` | **Loss:** Missing JS, SQL, shell and generated-client syntax coloring.

## Decided
1. Brackets and quotes close themselves when nothing follows, typing the closing one steps over it, a chosen text is put between them, Backspace removes the pair; the partner of the one at the caret is marked, also in 50 MB without holding the window up (look only so far, then stop).
2. Each section of a request (body, script, tests, docs, variables) keeps its caret, scrolling, folds and undo while the tab is open.
3. Text chosen in a request or an answer becomes a variable: a small dialog asks for the name and the level, and in a request the text is replaced by `{{name}}`. A value that looks like a secret is offered as one.
4. ⌘-click on an address opens it in the browser after showing where it leads, or makes a request of it.
5. "Edit as text" shows the whole `.api` file of a request, with the colours of our format, and errors at their line. It is written only when it can be read; both views are the same document, unsaved work is carried over both ways or asked about.
6. A mark in the margin says what is wrong when the pointer rests on it, and to VoiceOver. ⌥⇧F formats what the button formats. `:name` in an address and `{{?ask}}` have their own colours.
7. Colours for JavaScript, SQL and shell, so that generated code is coloured in each language: small grammars like those that exist, 1 MB in one frame's worth of work per screen.

For all of it: words on the screen in Thai with "request" and "collection" as they are, the look of `docs/design/README.md`, everything also by keyboard, no frame while nothing changes, nobody's typed text is lost without a word, secrets never on the screen or in a file by themselves. Add rows to `docs/differences.md` for what is different on purpose. Do not build what the rows do not ask for.

## Done when
`tools/blood.sh check --all-errors .`, lint of your files, and `tools/blood.sh test pkg/widget apps/desktop/request/http --skip-tag slow` and the numbers for typing into 1 MB before and after pass, with a test for each row; files under about 200 lines, one job each. A picture in `docs/design/screens/` (dark and light) for each new page or dialog, and you have looked at it. If you changed `main.blood`, a release build of `apps/desktop` too. Never run the whole suite.
Put several things into one command, compile seldom. `ok listed=… failed=0 refused=0` is the only proof of a pass, not the exit code.
Report: per ID what is done and how a person reaches it, what is left out and why, existing tests whose expectation changed, numbers where something can be slow, last lines of every command, what a reviewer should look at first.
