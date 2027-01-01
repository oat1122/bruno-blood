# `model`: types and contracts everyone codes against

Plain data, no disk, no network. Field lists are in the files; every public name has a `///` line.
The text format that carries these types is `docs/format.md`.

## Rules for callers

- **Ids.** `Id` is made at runtime by `Ids.next`. Screens keep an `Id`, never an index. When a file is read again,
  the loader gives the new document the old `id`.
- **Rows.** Every table row (`Pair`, `Variable`, `Assertion`, `Part`, ...) has `id`, `enabled` and `origin`.
  `origin` is the row's place in the file. Leave it alone when you change a row, leave it empty on a new one, and never
  copy it to another row.
- **Saving.** Each document keeps the file as it was read in `source`. Do not touch it: the writer compares with it and
  rewrites only the lines that changed. No `dirty` flags are needed.
- **All modes stay.** `Body` and `Auth` hold what was typed for every mode; `mode` picks the one that is used.
- **Secrets.** `Secret` prints as `<hidden>` and gives its text only through `open()`. Call that in `request/send` and in
  the Keychain layer, nowhere else. Password-like fields are `Sensitive`: turn typed text into one with
  `Sensitive.from_text`, and never save an `Unsaved` one to a file.
- **Errors.** `Failure.kind`, `FileError.kind`, `SecretError.kind` and `Problem.kind` are what the screen explains;
  `detail` is only for people who want the technical words.

## `model`

| File | Public |
|---|---|
| `id` | `Id` (`none` `exists` `number`), `Ids` (`new` `next` `split`) |
| `span` | `Span` (`exists` `text`) |
| `secret` | `Secret` (`new` `open` `is_empty`) |
| `sensitive` | `Sensitive` = `Plain(str)` `Stored(name)` `Unsaved(Secret)` (`from_text` `is_empty`) |
| `pair` | `Pair` for headers, parameters, form fields and gRPC metadata; `Note` for unknown `@` lines |
| `method` | `Method` (`from_text` `text` `is_safe`) |
| `parallel` | `Parallel` = `Auto` `Together` `Alone` (`within` `allows`) — the "send in parallel" label |
| `seq` | `Seq` (`none` `new` `exists` `between` `from_text` `text`) — place in the folder |
| `body` | `Body`, `BodyMode`, `Graphql`, `Part`, `PartValue`, `BodyFile` |
| `auth` | `Auth`, `AuthMode`, `Login`, `Ntlm`, `ApiKey`, `KeyPlace`, `AwsV4`, `EdgeGrid` |
| `oauth1` | `Oauth1`, `Oauth1Method`, `Oauth1Place`, `PrivateKey` |
| `oauth2` | `Oauth2`, `Oauth2Grant`, `CredentialPlace`, `TokenSource`, `Oauth2Extra`, `ExtraPlace` |
| `variable` | `Variable`, `DataType` |
| `operator` | `Operator` (`text` `from_text` `is_unary`), `OPERATORS` |
| `assertion` | `Assertion` |
| `script` | `Script`, `ScriptPhase` (`function`), `JavaScript`, `ScriptFile` |
| `settings` | `Settings` (`http_version`: `Inherit` = of the collection, then of the app), `Timeout`, `HttpVersion` |
| `message` | `Message`, `MessageFormat`, `GrpcKind` |
| `example` | `Example`, `ExampleResponse`, `ExampleFormat` |
| `request` | `Request`, `RequestKind`, `Grpc` |
| `app` | `App` (inside a request), `AppFile` (on its own) |
| `folder` | `Folder`, `Defaults` (headers, auth, vars and scripts a folder or collection gives the requests inside) |
| `collection` | `Collection`, `Config`, `Presets`, `ScriptFlow`, `ImportPath` |
| `proxy` `certificate` `openapi` | `Proxy`, `ProxyMode` · `Certificate`, `CertificateFiles` · `OpenapiSync` and its enums |
| `environment` | `Environment`, `SecretProvider`, `ExternalSecret` |
| `workspace` | `Workspace`, `Link` |
| `item` | `Item` (`order`: folders, apps, requests, scripts), `ItemKind` — the sidebar list, flat, linked by `parent` |
| `problem` | `Problem`, `ProblemKind` |
| `reserved` | `is_reserved(stem)` — `collection` `folder` `workspace` `environments` `node_modules` and Windows device names, in any letter case |

## `model.contract`

- **Files that other programs write too** go through `create` and `replace`, which never take the place of something the
  caller has not seen (`Exists`, `Changed`). `write` replaces whatever is there: only for the app's own files.
- Call `enter(folder)` for every folder a person chose. Below it no link is followed.
- `collection.edit` keeps the plan of a change to several files with `remember`, and undoes what is `unfinished` when the
  collection opens.

| File | Public |
|---|---|
| `event` | `SendEvent` = `Started` `Connected` `TlsDone` `RequestSent` `Headers` `Body` `Finished` `Failed` `Cancelled` (`is_last`) |
| `timing` | `Timing` in nanoseconds per phase, `Phase` |
| `failure` | `Failure`, `FailureKind`, `TlsReason` |
| `wire` | `WireRequest`, `WireBody`, `WireContent`, `WirePart`, `WireOptions`, `Header` |
| `response` | `Response`, `ResponseHead` (`header`), `Protocol` |
| `timeline` | `Timeline` (`answered()` is the place of the exchange that brought the answer, because those of scripts may follow it), `Exchange`, `SentRequest`, `Cause`, `LogLine`, `LogKind` |
| `check` | `TestResult`, `AssertionResult`, `CheckStatus` = `Passed` `Failed` `Skipped` `NotRun` |
| `result` | `SendResult` (`passed`), `Outcome` |
| `load` | `LoadResult` (`rate`), `LoadSecond`, `Latency`, `StatusCount`, `FailureCount` |
| `script_context` | `ScriptContext`, `ScriptOutcome`, `RunMode`, `VarLevel`, `VarLayer`, `VarChange`, `NextRequest`, `ScriptError` |

Services. All are `shareable`, so a worker thread may use them. The fake is an ordinary layer, open to every package's
tests: `provide { model.contract.Files.Fake } { ... }`.

| Service | Operations | Fake, and what drives it |
|---|---|---|
| `Files` | `read` `write` `create` `replace` `supersede` `remove` `dissolve` `info` `list` `make_folder` `move_to` `trash` `enter` `real_path` `was_empty` · plans: `remember` `unfinished` `forget` `claim` `release` `follow` `done` `progress` `expect` `gather` `secure` | `Files.Fake` · `FilesControl`: `put` `text_of` `fail_next` `trashed` `trash_to` |
| `Transport` | `start` `next` `cancel` | `Transport.Fake` · `TransportControl`: `reply` `reply_once` `requests`; build events with `answer(status, body)` and `refusal(kind, phase)` |
| `Clock` | `now` `wall` `sleep` | `Clock.Fake` · `ClockControl`: `advance` |
| `Secrets` | `get` `put` `remove` `keys` | `Secrets.Fake` · `SecretsControl`: `fail_next` |
| `ScriptSend` | `send` `run` | `ScriptSend.Fake` · `ScriptSendControl`: `answer_with` `asked` |

API READY
