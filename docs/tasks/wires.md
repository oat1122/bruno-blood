# Task: GraphQL, gRPC and API descriptions: the rest

Branch `feat/wires`, made from `main`. You are its only writer.
Yours: `apps/desktop/request/{graphql,grpc}/`, `apps/desktop/collection/` (a new page), `apps/desktop/openapi/spec/`, `pkg/request/grpc/`, and their tests.
Shared files (`apps/desktop/shell/{state,update,view,jobs,route,host,bar,menu}.blood`, `shortcut/command.blood`, `main.blood`, `package.blood`) take only the few lines that connect your part. If the job cannot be done inside this scope, make the smallest change outside it, say so, and go on. Another writer works on other gaps at the same time.

## What is missing
A comparison by reading found these gaps between the original (`$BRUNO`, read only) and ours. Read the original's code for each one first, then ours: if it is there already, say where and skip it. Paths in the rows start as follows: A = `packages/bruno-app/src`, C = `A/components`, E = `packages/bruno-electron/src`, L = `packages/bruno-cli/src`; ours start under `apps/desktop` without `.blood`; W = `pkg/widget`.

| ID | Feature | State | What there is |
|---|---|---|---|
| 05:62 · U15 | GraphQL pane | part | request/http/editor and update switch Query and Variables within Body. No independently sized variables pane. · `C/RequestPane/GraphQLRequestPane/index.js:9` | **Loss:** Query and variables share one editor instead of independently sized panes.
| 05:63 · U15 | GraphQL schema tools | part | shell/schema and request/http/graph support server, file, completion, checks and formatting. No editor hover-to-docs interaction. D279–280. · `C/RequestPane/QueryEditor/index.js:129` | **Loss:** No jump to schema docs directly from an editor reference.
| 05:64 · U15 | Query builder and explorer | part | request/graphql/view and update let users tick and search types. No draggable 200–600 width. D277–279. · `C/RequestPane/GraphQLRequestPane/index.js:109` | **Loss:** Cannot drag the query builder to a preferred width.
| 05:65 · U16 | gRPC request | part | request/grpc/view → shell/grpc has method, file, reflection, sample, stream and grpcurl. No import-directory picker. D345–346/380. X15 excluded. · `C/CollectionSettings/Protobuf/index.js:113` | **Loss:** Cannot add custom proto import directories in the gRPC flow.
| 04:81 · U12 | Collection settings | part | shell/defaults_view → collection/view and collection/form have seven pages, presets and certificates. No collection protobuf configuration editor. · `C/CollectionSettings/Settings/index.js:47` | **Loss:** No collection-wide list of proto files or import paths.
| 05:85 · U14 | gRPC response | part | shell/view:227 → request/grpc/answer:48 has messages, metadata and trailers. No gRPC Timeline tab. X15 excluded. · `C/ResponsePane/GrpcResponsePane/index.js:33` | **Loss:** Cannot inspect a gRPC timeline in its response panel.
| EX:09 · U10 | Spec from URL | part | openapi/spec/state has Pick, New and local Save. Remote fetch in openapi/sync/fetch is for sync. No direct URL action on the spec page. D392. · `E/ipc/apiSpec.js:202` | **Loss:** No URL input on the standalone API spec page.

13. No page for `.proto` files and import paths of a collection. Imported ones are used. New ones must be typed into `collection.api` · `bruno-app/src/components/CollectionSettings/Protobuf/index.js` (343 lines) · `proto_files`, `import_paths` in `apps/desktop`: nothing. Engine: `pkg/request/grpc/files.blood:31-32` · no row (345 is about where files may lie) · middle (rows X3)
15. gRPC on a `unix:` socket cannot be called. The app says so · `bruno-requests/src/grpc/grpc-client.js:94-127` · `pkg/request/grpc/API.md`, "What goes out" · row 336 · middle (rows E58)

## Decided
1. GraphQL shows the query and its variables together, with a divider that stays where it was put. The builder can be dragged from 200 to 600. ⌘-click or a key on a name in the query opens its documentation.
2. The settings of a collection have a page for its `.proto` files and import paths: chosen in the panel, kept relative to the collection, a file that is missing is marked. The gRPC page uses them and can add one.
3. The answer of gRPC has a timeline: when what was sent and came, metadata, status, with secrets veiled as in HTTP.
4. gRPC on `unix:` and `unix-abstract:` as far as macOS has it.
5. The page of API descriptions takes a URL (through the same way as the sync) and "make a collection of it".

For all of it: words on the screen in Thai with "request" and "collection" as they are, the look of `docs/design/README.md`, everything also by keyboard, no frame while nothing changes, nobody's typed text is lost without a word, secrets never on the screen or in a file by themselves. Add rows to `docs/differences.md` for what is different on purpose. Do not build what the rows do not ask for.

## Done when
`tools/blood.sh check --all-errors .`, lint of your files, and `tools/blood.sh test apps/desktop/request/graphql apps/desktop/request/grpc apps/desktop/collection apps/desktop/openapi/spec pkg/request/grpc --skip-tag slow` pass, with a test for each row; files under about 200 lines, one job each. A picture in `docs/design/screens/` (dark and light) for each new page or dialog, and you have looked at it. If you changed `main.blood`, a release build of `apps/desktop` too. Never run the whole suite.
Put several things into one command, compile seldom. `ok listed=… failed=0 refused=0` is the only proof of a pass, not the exit code.
Report: per ID what is done and how a person reaches it, what is left out and why, existing tests whose expectation changed, numbers where something can be slow, last lines of every command, what a reviewer should look at first.
