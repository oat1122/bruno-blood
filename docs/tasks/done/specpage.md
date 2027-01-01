# Task X3: the page of an API description

Branch `feat/spec-page`, made from `main`. You are its only writer. 
Write in `apps/desktop/openapi/spec/` (new, `desktop.openapi.spec`), `apps/desktop/shell/spec.blood` (new). Small hooks are allowed in `apps/desktop/shell/{state,update,view,jobs,route,host,bar,menu}.blood` and `apps/desktop/shortcut/command.blood`. Rows at the end of `docs/differences.md` tagged X3. X2 (sync) lives beside it in `apps/desktop/openapi/sync/` later: leave it alone.

Decided by the user's plan (Q15): a viewer of our own, drawn natively, with a button that makes a request in the app to try it. No Swagger UI, no web view.
Read first: `docs/design/README.md`, `apps/desktop/shell/README.md`, `docs/survey/07-import-openapi-mock.md` (rows on API specs), `pkg/convert/openapi/API.md` (reader), `pkg/convert/openapi/write/API.md` (export, W7), `docs/format.md` (`[spec]` of a workspace), `pkg/collection/workspace/`, the pages `apps/desktop/git/` and `apps/desktop/exchange/` as examples of a page of the window.
Reference, read only: `$BRUNO/packages/bruno-app/src/components/{ApiSpecPanel,ApiSpecTab,OpenAPISpecTab}/`, `.../Sidebar/ApiSpecs/`, `bruno-electron/src/ipc/apiSpec.js`, `.../utils/apiSpecs.js`, and their specs.

## Must
1. The descriptions of the workspace in the side bar: open one from a file, make a new one, make one from a collection (W7), rename, take off the list, move to the Trash (ask first). All eight or so commands of `apiSpec.js`, each with its answer here.
2. Two halves: the text (the editor of the app, YAML and JSON with colours, line of an error marked) and the view. The view follows the text after a pause, on a worker, never on the window; while the text is broken the last good view stays and says so. A description of 5 MB and 2,000 endpoints opens without a frame above 16 ms.
3. The view: title, version, servers, endpoints by tag, for each the parameters, the body and the answers with their schemas (nested, circles, `oneOf`, `allOf`, examples, nullable, deprecated), security. Search by path and words. A schema opens in place.
4. **Try it**: makes a request in a collection that the person picks, or opens the one that exists already, with the parameters, body example and auth mode of the description. Never sends by itself.
5. Saving, unsaved changes, changes from outside and closing follow the rules of the window (`README.md`: `guard_close`, `outside.blood`, `write`). Nothing a person typed gets lost silently.
6. A description is untrusted: Markdown in it goes through the reader of the app (raw HTML as text), addresses are shown before they open, nothing is fetched because it stands in the text.

## Done when
`check --all-errors`, lint of your files, your tests pass, a release build of `apps/desktop` works, pictures `docs/design/screens/spec-*.png` drawn by tests and looked at (dark, light, narrow, Thai), measured in tests: open 5 MB, typing in it, search, frames while nothing happens (0). Files under ~200 lines, one job each. Never run the whole suite.
Report: what it does, hooks in shared files, commands of the original left out with reasons, numbers, last lines of every command.
