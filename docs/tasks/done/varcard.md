# Task U21 (rest): what a variable stands for, where it is used

Branch `feat/varcard`, made from `main`. You are its only writer. 
Write in `apps/desktop/variables/card/` (new, `desktop.variables.card`), `apps/desktop/shell/card.blood` (new), and the smallest additions in `pkg/widget/input/`, `pkg/widget/assist/` and `pkg/widget/editor/core/` that tell which `{{name}}` is under the pointer. Small hooks in `apps/desktop/shell/{state,update,view,jobs,route,host}.blood` and `apps/desktop/shortcut/command.blood` (one row; the keys must be free). Rows at the end of `docs/differences.md` tagged U21.

Read first: `docs/survey/05-ui-request-response.md` row U4, `docs/design/README.md`, `apps/desktop/shell/README.md`, `apps/desktop/shell/{assist,variables,trust,environments,ahead,held}.blood`, `apps/desktop/variables/panel/` (the panel that lists what a request gets: it knows level, value and secrets by the same rules as a send; use it, do not work the rules out again), `pkg/widget/assist/`, `pkg/widget/editor/core/API.md` (marks, `Hovered`).
Reference, read only: `$BRUNO/packages/bruno-app/src/utils/codemirror/{brunoVarInfo,addToScopeSwitcher,goToVariableDefinition}.js`, `e2e/tests/variable-tooltip/`.

## Must
1. Resting the pointer for 300 ms on `{{name}}` in the address, a table, the body, GraphQL variables, settings of a folder or collection, and an environment opens a card beside it: name, level, value as it is sent (with what it is made of when it holds other variables), and what it hides from lower levels. The same card opens by key for the name at the caret, and Escape gives the focus back.
2. The value can be changed there when the level can be written (request, folder, collection, environment, workspace): saved where it is defined, by the way that exists for that level (a request that is open gets the edit in its tab; a file by the ways of `Catalog`), undone like other edits there. Read only with the reason: `.env`, the computer, made up for each send, from an answer, inherited by an environment (then the button leads to the parent).
3. An unknown name: says so and offers the levels where it can be made, as the original does; the new row is there and has the value typed in the card.
4. A button leads to where it is defined: tab, table and row, focused.
5. Secrets: masked, with the eye that exists; read from the Keychain only when the eye is pressed, never for the card itself; never in a label for VoiceOver, never copied unless shown; a value made of a secret is masked too. In a collection that is not trusted nothing more is shown than the panel shows.
6. Quiet: no work and no frame while the pointer does not rest on a name; the card goes away with typing, scrolling, another tab, a click elsewhere; it never covers the name; it stays in the window; it can be reached with the pointer without closing. Thai and long values wrap, with a limit.

## Done when
`check --all-errors`, lint of your files, your tests and the tests of the parts you touched pass, property test: 2,000 random places in long texts with Thai: the card is about the name under the pointer or absent; frames while idle 0; `tools/blood.sh build apps/desktop --release -o <scratch file>` works; pictures `docs/design/screens/card-*.png` by tests, looked at by you, dark and light. Restore pictures you did not mean to change. Files under ~200 lines. Never run the whole suite.
Report: what it does, hooks in shared files, numbers, pictures, last lines of every command, what is not done.
