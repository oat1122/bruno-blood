# Task W12: `import` and `docs` on the command line

Branch `feat/cli-import`, made from `main`. You are its only writer. 
Write in `apps/cli/import/`, `apps/cli/docs/` (new) and `pkg/convert/docs/` (new, the page as text, pure), plus the two names in `apps/cli/main.blood`, and rows at the end of `docs/differences.md` tagged W12.

Read first: `docs/survey/03-scripting-cli.md` (P14, the part about `import` and `docs`), `docs/plan.md` section 3 Q14 (a page without JavaScript), `apps/cli/run/` (options with `cli.Command`, refusals with the numbers of `bru`), `pkg/collection/exchange/API.md`, `apps/desktop/catalog/imports.blood` and `said.blood` (which reader for which file, and what people are told), `pkg/runner/report/html*.blood` (a page without JavaScript that hides nothing it should show and shows no secret).
Reference, read only: `$BRUNO/packages/bruno-cli/src/commands/{import,docs}.js` with their tests, `packages/bruno-common/src/api-docs/`.

## Must
1. `bruno-blood import <kind or auto> --source FILE --output FOLDER [--collection-name …]` with the option names of `bru import` where they mean the same: OpenAPI, WSDL later (leave the place), Postman, Insomnia, OpenCollection, a folder of Bruno, a workspace of Bruno. What was not brought is told on stderr in the words of the app. Move what the window and you both need out of `apps/desktop/catalog/` into a package only if it is a move without a change of what it does, and say so.
2. No network: an address as the source is refused with a line that says what to do, unless the original fetches; then fetch through `request.send` with a limit of 32 MB and no sign-in, `http` and `https` only.
3. Secrets of an import go into the Keychain like in the window. **In tests only `Secrets.Fake`. Never run the built program so that it writes into the Keychain of this Mac.** Give `--no-secrets`, which leaves them out and says which.
4. `bruno-blood docs [FOLDER] --output FILE.html`: one file, no JavaScript, opens without a network, printable, light and dark by the system, in the look of the app. Folders, requests, parameters, headers, bodies, examples, docs in Markdown (raw HTML is shown as text). No value of a secret, password or token, no value of an environment unless asked for. 5,000 requests in time and size in proportion.
5. Files are written whole or not at all, an existing one only with `--force`. Exit numbers of `bru`.

## Done when
`check --all-errors`, lint of your files, `tools/blood.sh test apps/cli/import apps/cli/docs pkg/convert/docs` pass, a release build of `apps/cli` works; files under ~200 lines, one job each. Never run the whole suite.
Report: options and numbers, cases ported and left out with reasons, measured time for 5,000 requests, last lines of every command.
