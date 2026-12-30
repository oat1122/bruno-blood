# R1, engine half: is every feature of the original there?

Ours: `bruno-blood-parity` at 49e45ba4. Original: `bruno` at 820a6da8d. Read only: nothing was built, run or tested.
"There" means: seen in our code, with a way to it from the window or the command line, and a test that names it. The tests were read, not run.

## Counts

| Verdict | Rows |
|---|---:|
| there | 67 |
| other (differs on purpose, has a row in `docs/differences.md`) | 58 |
| part | 10 |
| missing | 10 |
| not wanted | 4 |
| in work now (D5, D9, X15, W12) | 7 |
| **all** | **156** |

140 rows come from the lists (01: 23, 02: 62, 03: 21, 07: 34). 16 rows (X1-X16) are things the lists left out.
The 20 rows "part" and "missing" are 19 gaps, because one gap can touch several rows. 4 of the 19 have a row in `docs/differences.md`. 15 have none.

## Gaps, most painful first

Paths of the original are under `packages/`. Paths of ours are under the worktree. "No row" = nothing about it in `docs/differences.md`.

| # | Rows | Gap: what a person loses | Original | Ours: what was looked at | Row | Size |
|---|---|---|---|---|---|---|
| 1 | E26 | An answer with both `Content-Length` and `Transfer-Encoding: chunked` fails as a whole. Bruno reads it. Some older servers and gateways do this | `bruno-requests/src/network/content-length-with-transfer-encoding.js:12`, used in `bruno-requests/src/utils/agent-cache.ts:303` | `pkg/net/h1/fields.blood:79-83` refuses it, called from `response.blood:110`. Two tests want the refusal: `review_tests.blood:41-42`, `response_tests.blood:73` | no row | small |
| 2 | S19 | CLI `run` does not write variables that scripts changed back to the files. A login step whose token is used by the next run stops working | `bruno-cli/src/utils/persist-variables.js` (516 lines), `bruno-cli/src/commands/run.js:770,861,902` | `persist`, `write.?back`, `set_env` in `apps/cli`: nothing. Rows 218-219 speak of the window only | no row | middle |
| 3 | X1 | Tags of a request cannot be seen or changed in the window, only those of a folder. The runner and the CLI do filter by them | `bruno-app/src/components/RequestPane/Settings/Tags/index.js`, `Settings/index.js:119-124` | `apps/desktop/request/http/settings.blood:5` (`enum Setting` has no tags). `tags` in `apps/desktop`: only folders, `collection/form.blood:106`. Engine: `pkg/collection/format/request.blood:16`, `pkg/runner/plan/order.blood:34` | no row | small |
| 4 | X4 | No client certificates for the whole app. They must be set again in each collection | `bruno-electron/src/store/preferences.js:33,518`, `ipc/network/cert-utils.js:224-227`, `bruno-app/src/components/Preferences/ClientCertSettings/index.js` | `certificates` in `apps/desktop/settings`: nothing. Only `apps/desktop/collection/form.blood` and CLI `--client-cert-config` | no row | middle |
| 5 | E24 | Answers in Shift_JIS, EUC-JP, EUC-KR, GBK, GB18030, Big5, KOI8-R, windows-1250, -1251 and more are unreadable, and nothing says why | `bruno-electron/src/utils/common.js:92-101`, `bruno-cli/src/utils/common.js:27-30` (iconv-lite) | `pkg/net/decode/charset.blood:10-39`: utf-8, utf-16, windows-1252, iso-8859-x, tis-620, windows-874. All else becomes UTF-8. `apps/desktop/response/body/charset.blood` asks the same decoder | no row | middle |
| 6 | E9 | After a send nobody says which `{{variables}}` had no value. The text `{{x}}` just goes out | `bruno-electron/src/ipc/network/index.js:970-977`, `bruno-app/src/components/ResponsePane/UnresolvedVariablesInfo/index.js:77-114` | `unresolved`, `missing`, `unknown`, `no_value` in `pkg/request`, `pkg/model`, `apps/desktop`: only the page for code samples knows them (`apps/desktop/code/view.blood:76`). U21 is about the editor, not the answer | no row | small |
| 7 | I13 | An environment cannot be exported by itself. Import works | `bruno-electron/src/ipc/collection.js:1035`, `bruno-app/src/components/Environments/Common/ExportEnvironmentModal/index.js` | `export` in `apps/desktop/environment` and `apps/desktop/shell/environments.blood`: import only. `exchange/state.blood` (`enum Outlet`): Postman, Openapi | row 419 names it for Bruno but does not say that ours has none | middle |
| 8 | X2 | The colour of an environment is kept in the file, but never shown and cannot be set. People use it to see that they are on production | `bruno-electron/src/ipc/collection.js:1013`, `ipc/global-environments.js:271`, `bruno-app/src/components/Environments/EnvironmentSelector/index.js:33,50,74` | `color` in `apps/desktop/environment` and `apps/desktop/shell`: nothing. Kept by `pkg/collection/format/collection.blood:97` | no row | small |
| 9 | S17 | CLI has no `--http-version 1.1/2/auto`. A CI script with it stops with a usage error | `bruno-cli/src/commands/run.js:199` | all of `apps/cli/run/options.blood`: no such option. Row 139 lists other options | no row | small |
| 10 | I22 | A workspace cannot be exported as a ZIP, nor imported from one | `bruno-electron/src/ipc/workspace.js:353,413,415`, `bruno-app/src/components/RequestTabs/CollectionHeader/index.js:346` | `workspace` with `zip` or `export` in `apps/desktop` and `pkg`: nothing. A workspace folder can be imported | row 411 says only that this one window takes no workspace ZIP. Export: no row | middle |
| 11 | E30, S3, X10 | Scripts lack `req.onFail`, `bru.getOauth2CredentialVar`, `bru.resetOauth2Credential`. `{{$oauth2.<id>.<field>}}` stays as text | `bruno-js/src/bruno-request.js:418`, `bruno-js/src/bru.js:664,676`, `bruno-electron/src/ipc/network/index.js:633,1144` | each name in `pkg/script/{api,expect,js,value}`: nothing | rows 334, 335. `resetOauth2Credential`: no row | middle |
| 12 | S16 | In the runner the requests cannot be dragged into another order | `bruno-app/src/components/RunnerResults/RunConfigurationPanel/index.jsx:61,303,381` | `drag`, `move` in `apps/desktop/runner`: nothing. Choosing, tags, delay, filters, run again and the answer are there | no row | middle |
| 13 | X3 | No page for `.proto` files and import paths of a collection. Imported ones are used. New ones must be typed into `collection.api` | `bruno-app/src/components/CollectionSettings/Protobuf/index.js` (343 lines) | `proto_files`, `import_paths` in `apps/desktop`: nothing. Engine: `pkg/request/grpc/files.blood:31-32` | no row (345 is about where files may lie) | middle |
| 14 | E29 | Saving an answer offers a poor name. `filename=x.pdf` without quotes, `filename*=` and the name in the address are not read. A PDF or ZIP then becomes `response.bin` | `bruno-electron/src/ipc/network/index.js:2391-2431` | `apps/desktop/response/jobs.blood:88-112` | no row | small |
| 15 | E58 | gRPC on a `unix:` socket cannot be called. The app says so | `bruno-requests/src/grpc/grpc-client.js:94-127` | `pkg/request/grpc/API.md`, "What goes out" | row 336 | middle |
| 16 | E62 | WebSocket without `permessage-deflate`. It works, with more bytes | `bruno-requests/src/ws/ws-client.js:129` | row 227 itself, `pkg/request/websocket` | row 227 | middle |
| 17 | S17 | CLI ends an endless loop of `setNextRequest` with 1, not 3 | `bruno-cli/src/constants.js:16`, `commands/run.js:980` | `apps/cli/run/command.blood:37` gives 1 or 0. The loop is found in `pkg/runner/batch/settle.blood:12` | no row | small |
| 18 | E23 | An answer packed with `compress` (LZW) is shown as it came. Ours does not ask for it, but asks for `zstd` | `bruno-common/src/headers/default-headers.ts:28` | `pkg/net/decode/stream.blood:29-33`, `pkg/request/prepare/headers.blood:64` | no row | small |
| 19 | X7 | No code from a saved example | `bruno-app/src/components/ResponseExample/ResponseExampleTopBar/index.js:190` | row 302 itself | row 302 | small |

One loss is on purpose but will hurt: row 219. In the window, collection and global variables set by a script are gone when the folder closes. Bruno writes them to the file.

## `docs/differences.md`

Rows missing: gaps 1-6, 8, 9, 12-14, 17, 18, the export half of 10, `resetOauth2Credential` of 11, and "Generate Collection" on the API spec page (`bruno-app/src/components/Sidebar/ApiSpecs/ApiSpecItem/getApiSpecMenuItems.js:5`; ours: import the file with ⌘I).

Rows to mend:
- 139: add `--http-version` if it stays out.
- 419: say plainly that an environment cannot be exported.
- 429: say that client certificates for the whole app are missing too.
- 330, 331: the last column (work id) is missing.

No row was found that says something false. The rows were read, but not each one was checked against the code.

## Not proven

- E16: no test names `localhost`, so the order "IPv6 first" was not seen.
- F22: the shim for examples with status and statusText swapped was not looked for.
- E59: seen in the description of the package, not in a test by name.
- Being worked on and left alone as told: D5, D9, D20, U21, X9, X15, X17, W12, B11, findings of `compat/script/README.md`.

## Full table

F = 01-formats, E = 02-request-engine, S = 03-scripting-cli, I = 07-import-openapi-mock, in the order of the lists. X = not in the lists. "Row" = line of `docs/differences.md`.

| Id | Feature | Verdict | Where |
|---|---|---|---|
| F1 | Common data model | there | `pkg/model/` · tests in place (40) |
| F2 | Tell the format of a folder | there | `pkg/collection/exchange/source` · "OpenAPI and Swagger markers survive truncation…" |
| F3 | Read a `.bru` request | other | row 7: read by import only, not opened in place · `pkg/convert/bru` · blocks_tests |
| F4 | Write a `.bru` request | not wanted | `docs/goals.md`: own format, import one way; row 7 |
| F5 | `collection.bru`, `folder.bru` | other | row 7 · `pkg/convert/bru/config.blood` |
| F6 | Environment `.bru` | other | row 7 · `pkg/convert/bru/rows.blood:71` (keeps the colour, see X2) |
| F7 | Examples in `.bru` | other | row 7 · `pkg/convert/bru` |
| F8 | Request `.yml` | other | row 7: read only · `pkg/convert/yml/item.blood` · mapping_tests |
| F9 | `opencollection.yml`, `folder.yml` | other | row 7 · `pkg/convert/yml/root.blood` |
| F10 | Environment `.yml` | other | row 7 · `pkg/convert/yml` |
| F11 | `bruno.json` | other | row 7 · `pkg/convert/bru/config.blood` |
| F12 | `.env` and process variables | other | rows 179, 317, 419 (read, never written) · `pkg/collection/open/dotenv.blood` |
| F13 | `workspace.yml` | other | rows 314-320 · `pkg/collection/workspace` · "the list tells where each collection is…" |
| F14 | Global environments, rename mends `extends` | there | `apps/desktop/environment` · "a new name goes with the environments that extend it" |
| F15 | Scan the collection tree | there | `pkg/collection/open` · "a cached tree matches a fresh one…", link_tests |
| F16 | `seq` and order in the side bar | other | row 14 · `pkg/runner/plan/order_tests.blood:16` |
| F17 | File names, copy, move | there | `pkg/collection/edit` · stale_plan_tests, recovery_race_tests |
| F18 | Secrets kept outside the files | other | rows 12, 13 · `pkg/mac/keychain` · "a secret is stored, replaced, listed and forgotten" |
| F19 | Check and fill values on save | there | `pkg/collection/format` · "every example in the format page reads… and writes back as it was" |
| F20 | Convert a collection from bru to yml | not wanted | row 418 (keeps `.api`), row 7 |
| F21 | Mock server files | other | rows 321-325 · `pkg/mock/files` · bruno_tests |
| F22 | Shims for older files | there | `pkg/convert/yml/item.blood:26` (`runtime.auth`) · swapped status/statusText in examples not proven |
| F23 | `.lua` beside the request | there | `pkg/collection/edit` · "a script stays with its request when another one took the old name of both" |
| E1 | Fill in `{{x}}` | there | `pkg/request/vars/render.blood` · render_tests:14 |
| E2 | Order of variables | there | `pkg/request/prepare` · precedence_tests:42 |
| E3 | Typed variables | there | `pkg/request/vars` · render_tests:113 (big numbers: row 17) |
| E4 | Random variables | there | `pkg/request/fake` · "all 118 mock and two time variables resolve" |
| E5 | Prompt `{{?name}}` | there | `apps/desktop/shell/asking.blood` · asking_tests:19 |
| E6 | `process.env.*` with workspace `.env` | there | `apps/desktop/shell/sender.blood:140` · render_tests:14 |
| E7 | Path parameters, also inside a segment | there | wire_tests:29 · runner "two path variables share a segment…" |
| E8 | encodeUrl | there | interpolation_tests:44-61 · switch in request settings |
| E9 | Tell which variables were not found | missing | gap 6 |
| E10 | Merge headers and auth of three levels | there | wire_tests:3 |
| E11 | All body kinds, comments in JSON | there | `pkg/request/prepare/body.blood:45,70` · wire_tests:52 |
| E12 | multipart, own boundary, `multipart/mixed` | there | `pkg/request/prepare/multipart.blood` · wire_tests:65,112 |
| E13 | Large files sent in pieces | there | `pkg/request/send` · "a file goes up in pieces, and once more from its start…" |
| E14 | HTTP/1.1 | there | `pkg/net/h1` · client_tests, attack_*_tests |
| E15 | Automatic headers and omitting them | there | `pkg/request/prepare/headers.blood` · wire_tests:23,29 (Accept-Encoding differs, see E23) |
| E16 | localhost on IPv6 and IPv4 | there | `pkg/net/h1` · "overlapping dials keep the first eligible…" · no test names localhost, order not proven |
| E17 | Choose the HTTP version | other | rows 288, 429 · request and collection settings (CLI option: gap 9) |
| E18 | HTTP/2 | there | `pkg/net/h2` · "two sends over one HTTP/2 connection…" |
| E19 | Redirects | other | row 9 · `pkg/request/redirect` · its tests |
| E20 | Forward Authorization | other | row 9 · switch "Forward auth across hosts" |
| E21 | Time limit and cancel | there | `pkg/request/send` · "a cancel ends a send within 50 ms…" |
| E22 | Server-sent events | there | `apps/desktop/response/stream` · events_tests (rows 303-304) |
| E23 | Unpack answers | part | gap 18: no `compress` · rest `pkg/net/decode/stream.blood:29-33` |
| E24 | Charsets of answers | part | gap 5 |
| E25 | Large answers, preview limit | other | rows 50, 429 |
| E26 | Content-Length together with Transfer-Encoding | missing | gap 1 |
| E27 | Timeline | there | `apps/desktop/response/timeline` · "a whole send… gives the answer with its timeline" |
| E28 | Response time over all hops | there | `pkg/request/send` · "waiting for the first byte excludes the upload" |
| E29 | Save an answer to a file | part | gap 14 |
| E30 | `req.onFail` | missing | gap 11, row 334 |
| E31 | Check certificates, own CA | there | `apps/desktop/settings/view.blood:62` · `pkg/mac/tls` |
| E32 | Switch the check off | there | same place, CLI `--insecure` |
| E33 | Client certificates | other | rows 49, 67, 68 · collection settings (app-wide ones: X4) |
| E34 | SSL session cache | other | rows 139, 426 |
| E35 | HTTP and HTTPS proxy | there | `pkg/net/proxy` · "CONNECT asks for the target with the sign-in…" |
| E36 | SOCKS4, SOCKS5 | there | `pkg/net/proxy/socks_tests.blood` (row 175) |
| E37 | Proxy of the system | there | `pkg/mac/proxy` · "the environment comes before macOS, field by field…" |
| E38 | PAC | there | `pkg/mac/proxy` · "the proxy of the app counts only when…" (rows 167-176) |
| E39 | Cookie jar | other | rows 51, 52 · `pkg/request/cookie` |
| E40 | Cookies kept on disk | there | Keychain · `apps/desktop/cookie` · "a cookie with a date is there again, one without is not" |
| E41 | none / inherit | there | wire_tests:3 |
| E42 | Basic, bearer | there | "basic, bearer and API keys replace existing headers…" |
| E43 | API key | there | "a key in the query keeps the address and replaces only its own name" |
| E44 | WSSE | there | "WSSE hex digest then base64" |
| E45 | Digest | other | rows 36, 37 |
| E46 | NTLM | other | rows 354-356 |
| E47 | AWS v4, profile | other | row 38 |
| E48 | OAuth 1 | there | "the values go into the header, the query or the form" |
| E49 | Akamai EdgeGrid | there | "EdgeGrid signed header order…" (row 37) |
| E50 | OAuth 2, four grants | other | rows 57-66 |
| E51 | Send GraphQL, broken variables stop it | there | `pkg/request/prepare/body.blood:68` · wire_tests:52 |
| E52 | GraphQL introspection | other | row 285 |
| E53 | gRPC, four kinds | there | "all four kinds work with the schema of the server and with a file…" |
| E54 | Load `.proto` | other | row 345 (settings page: X3) |
| E55 | JSON to protobuf and back | there | "a call… through the schema", row 337 ff. |
| E56 | gRPC reflection | there | "a server tells its schema in the new and the old version…" |
| E57 | gRPC address with a path | there | "a method goes behind the path and before the query" |
| E58 | gRPC on a Unix socket | missing | gap 15, row 336 |
| E59 | Metadata `-bin` | there | `pkg/request/grpc/API.md` "What goes out" and its tests |
| E60 | Example message | there | `apps/desktop/request/grpc/update_tests.blood:24` |
| E61 | grpcurl command | there | `apps/desktop/request/grpc/command.blood` · "a plain call becomes one command…" |
| E62 | WebSocket | part | gap 16, row 227 · rest `pkg/request/websocket` |
| S1 | Run Lua per phase | there | `pkg/script/engine` · limit_tests, cancel_tests |
| S2 | JSON to Lua and back | there | `pkg/script/value` · roundtrip_tests |
| S3 | `bru` functions | part | gap 11: no `getOauth2CredentialVar`, `resetOauth2Credential` · all other names of the survey found in `pkg/script/api` |
| S4 | `req`, `res`, query | there | `pkg/script/api/http` · request_tests, response_tests (`onFail`: E30) |
| S5 | `test`, `expect` | other | row 83 · `pkg/script/expect` |
| S6 | JSON Schema | in work | D5 |
| S7 | Libraries for scripts | in work | D9 |
| S8 | `require` of files in the collection | in work | D9 |
| S9 | 28 assertion operators | there | `pkg/model/operator.blood`, `pkg/script/check` |
| S10 | Variables after the answer | other | rows 23, 24 |
| S11 | Order of scripts of three levels | there | "every level runs in the order of both flows" |
| S12 | Errors and console | there | `pkg/script/trace` · "a failure shows its line between its neighbours" |
| S13 | A send with scripts | there | `pkg/runner/pipeline` · "what a script does to a request arrives at the server" |
| S14 | Scripts for gRPC | in work | X15 |
| S15 | Run a collection or folder | other | rows 10, 132 · `pkg/runner/batch` |
| S16 | Runner screen | part | gap 12: no own order · rest `apps/desktop/runner` · runner_tests |
| S17 | CLI `run` | part | gap 9: `--http-version`; gap 17: exit code 3 |
| S18 | Reports JSON, JUnit, HTML | other | rows 76-79 · `pkg/runner/report` |
| S19 | CLI writes changed variables back | missing | gap 2 |
| S20 | CLI `import` | in work | W12 |
| S21 | CLI `docs generate` | in work | W12 |
| I1 | Postman v2 import | there | `pkg/convert/postman/read` (rows 69-75) |
| I2 | Postman v3 import | there | `pkg/convert/postman/read/v3` |
| I3 | Turn Postman scripts | other | rows 106-116, 233-271 · `pkg/convert/js`, Lua instead of JavaScript |
| I4 | Postman environment import | there | `apps/desktop/shell/imports_tests.blood:3` |
| I5 | npm package report | other | row 412 |
| I6 | Export to Postman | other | rows 156-166 · exchange_tests:112 |
| I7 | Insomnia import | other | rows 199-217 |
| I8 | OpenAPI 3 import | other | rows 146-153 |
| I9 | Swagger 2 import | other | row 150 |
| I10 | WSDL import | other | rows 432-439 |
| I11 | OpenCollection in one file, both ways | other | import: `pkg/convert/bundle`, row 308 · export: none, row 406 |
| I12 | Bruno JSON import | there | `pkg/convert/bundle/read_tests.blood:7` (rows 308, 309) |
| I13 | Environment import and export | part | gap 7: no export |
| I14 | Export to OpenAPI | other | rows 326-331 |
| I15 | curl to request | other | rows 25-29 · `pkg/convert/curl` |
| I16 | Sources of an import | other | rows 383-386, 413 |
| I17 | Write the imported collection | other | row 409 |
| I18 | Import screens | other | rows 408-415 |
| I19 | Bulk import | other | rows 410, 411 |
| I20 | Share a collection | other | rows 406, 407 |
| I21 | ZIP of a collection | other | rows 407, 411 · `apps/desktop/exchange/update_tests.blood:85` |
| I22 | ZIP of a workspace, export and import | missing | gap 10 |
| I23 | Clone from Git | other | rows 196-198 |
| I24 | OpenAPI sync, engine | other | rows 370-379 |
| I25 | Approval and automatic check | there | "trusted automatic checks obey the per-computer interval…" |
| I26 | OpenAPI sync, screen | there | `apps/desktop/openapi/sync` · "connect by file, review conflict and removal…" |
| I27 | API spec files | other | row 392 (no URL) · no "Generate Collection" on the page, use ⌘I (no row) |
| I28 | API spec viewer | other | rows 390-396 |
| I29 | Mock server, engine | there | `pkg/mock/engine` · its tests |
| I30 | Mock server, files | other | rows 321-325 |
| I31 | Mock from a spec or examples | there | `apps/desktop/mock` · "a new server starts from saved examples, OpenAPI or a server of Bruno" |
| I32 | Mock server, screen | there | `apps/desktop/mock` · window_tests |
| I33 | GraphQL docs explorer | there | `apps/desktop/request/graphql` (rows 277-286) |
| I34 | CLI `import` | in work | W12 |
| X1 | Tags of a request (not in the lists) | part | gap 3 |
| X2 | Colour of an environment | missing | gap 8 |
| X3 | Protobuf settings of a collection | part | gap 13 |
| X4 | Client certificates for the whole app | missing | gap 4 |
| X5 | Edit `.env` files in the app | other | row 419 |
| X6 | Scratch requests without a collection | other | row 416 |
| X7 | Code from an example | missing | gap 19, row 302 |
| X8 | App-wide HTTP version, preview limit, default folder | other | row 429 |
| X9 | Clear caches | other | row 426 |
| X10 | `{{$oauth2.<id>.<field>}}` | missing | gap 11, row 335 |
| X11 | Collection and global variables set by a script in the window | other | row 219: kept until the folder closes, not written |
| X12 | CLI `--sandbox`, `--cache-*`, `--verbose` | other | row 139 |
| X13 | Defaults for new requests | there | `apps/desktop/collection/form.blood` · defaults_files_tests:22 |
| X14 | Safe and developer mode | other | rows 11, 425 |
| X15 | App pages | not wanted | `docs/goals.md:120`, row 357 |
| X16 | HTML and PDF answers drawn as pages | not wanted | `docs/goals.md:108-109` |
