# X4 · Loopback mock servers

## X5 integration

```blood
namespace mock.engine
pub fn route_path(url: str) -> str
pub fn Server.add(mut s: Server, method: str, url: str, move answer: Answer)
pub fn choose(server: view Server, asked: Asked) -> Chosen
pub fn start(move server: Server) -> Live needs { std.sys.Net, std.sys.Poll } fails { StartError }
pub fn Live.serve(live: Live) needs { std.sys.Net, std.sys.Poll } fails { std.sys.IoError }
pub fn Live.change(live: Live, server: Server)
pub fn Live.batch(live: Live) -> Vec<Entry>
pub fn Live.stop(live: Live)
pub fn Live.release(move live: Live) needs { std.sys.Net, std.sys.Poll }
```

Keep a [Server](engine/server.blood) in the editor. Call `add` for each answer. It groups requests by uppercase method
and normalized path. When editing a route directly, apply `route_path` to the URL and uppercase its method.
An answer has a `model.ExampleResponse`, `.All` or `.Any`, and ordered rules. Sources are `header`, `query`,
`body` and `path`. Use the operators in [the grid tests](engine/operators_tests.blood).
A blank source disables a condition. The first passing ruled answer wins, then the first fallback.

Pass `Asked { method, target, headers, body }` with a request target like `/pets/42?a=b` to preview.
The returned `Chosen` includes status, headers, body, delay, reason and candidate checks. Binary bodies are Base64.
Indices refer to this snapshot only. A selected candidate with an invalid response can still give status 500.
Use stable page IDs for edits. Keep existing origin spans on rows and leave origins empty on new rows.

Run networking in the app's worker scope. See [live tests](engine/live_tests.blood) for two workers.

```blood
let live = mock.engine.start(server.clone())?
defer live.release()
scope {
    let worker = fork { try live.serve() }
    defer { live.stop(); assert std.tasks.Task.join_ok(move worker).is_ok() }
    // Drive the command loop here.
}
```

Handle worker errors in the app. `start` binds 127.0.0.1 synchronously. Default port is 4000, port 0 selects an
ephemeral port. Use `live.port` for display. `StartError.Taken { port, next }` suggests a free higher port when possible.
Keep the same Live for changes on its own port. Stop, join and release before a port change. One worker per
server. No subprocess, periodic server timer or UI polling is needed for shutdown.

- On edit or successful reload call `live.change(server)`. A delayed reply keeps its previous bytes.
- While watching, drain `live.batch()` every 300 ms. It returns up to the latest 500 decisions in order.
  Time is monotonic nanoseconds. Delay is configured milliseconds. The batch omits bodies, headers and query strings.
  The preview trace is available through `choose`. Stop cancels delayed writes. A decision can be logged before delivery.
- The worker accepts up to 256 sockets. Heads are bounded to 16 KiB and 128 fields, bodies to 10 MiB.
  Incomplete reads and stalled writes time out after 10 seconds. It handles Content-Length and chunked requests.
  Compressed request bodies are refused. Blood's HTTP parser restricts method tokens to its supported verbs.
- Regex uses Blood's runtime matcher and bounded PCRE fallback. Patterns over 2,048 bytes and subjects over
  256 KiB fail closed. Regular expression syntax and Unicode behavior can differ from JavaScript.

## Files

```blood
namespace mock.files
pub fn read(text: str) -> File fails { model.Problem }
pub fn write(file: File) -> str fails { model.Problem }
pub fn load(path: str) -> Option<File> needs { model.contract.Files } fails { Error }
pub fn list(root: str) -> (Vec<(str, File)>, Vec<str>) needs { model.contract.Files } fails { Error }
pub fn save(root: str, path: str, mut file: File) -> str needs { model.contract.Files } fails { Error }
pub fn from_collection(items: [model.Request]) -> mock.engine.Server
pub fn from_spec(openapi: str, options: Options = Options {}) -> mock.engine.Server fails { model.Problem }
pub fn from_bruno(text: str) -> Import fails { model.Problem }
```

Use the absolute workspace or collection directory for `root`. List returns readable (path, file) pairs and
unreadable paths. Load returns None for a missing file. Keep the last good snapshot if loading fails.
Keep the whole `File` including its source while editing `file.server`. Disable saving when `read_only`.
For a new server use `File { server }` and an empty path. Otherwise pass the returned path back to save.
Save checks duplicate names, keeps the existing filename and uses `Files.replace` to detect a concurrent edit.
On success the returned path and refreshed origins belong to the saved version. Use the existing collection
file service for Trash. See [the format](../../docs/format.md#10-mock-server-x4).

Supply loaded requests, in collection order, to `from_collection`. Tree items are summaries. For specs pass JSON
or YAML text. Set `Options { generate: true, seed: 1 }` to generate schema examples. Only local references are
followed. For a Bruno YAML import show `Import.dropped`, then save `Import.file` as a new native file.
The source YAML is never rewritten. X5 owns the choice to start automatically.

## Reference checks

The original suite contains 112 declarations, counting each parameterized table once.
The port groups related assertions in Blood. It reads only local fixtures and uses loopback sockets.

| Reference file | Declarations | Coverage |
|---|---:|---|
| mock-rule-operators | 8 | 106 rows × 3 string sources, 105 body rows, coverage controls and key cases |
| mock-rule-matcher | 19 | Typed values, missing keys, AND/OR, candidate order, trace, masking, empty sources across saves |
| mock-server-path-params | 8 | Exact, shape order, decoding, equal shapes, independent names and no route |
| mock-server-request-errors | 2 | HTTP errors and log for malformed JSON and interim response |
| mock-example-generator | 3 | Numeric bounds including deterministic fallback without faker |
| mock-spec-routes | 19 | OpenAPI and Swagger examples, status ordering, media, schemas and local references |
| mock-response-routes | 5 | Missing, malformed, unsupported, path normalization and grouped route table |
| mock-server-port | 4 | Occupied, suggestion, free and same live server on edit. Uses only loopback, so no wildcard listener fixture |
| mock-server-store | 44 | Native equivalents below |

Store case numbers are declaration order, counting `it.each` once.

- 1–3, 7, 10–17, 19, 21, 25–28, 31–32, 34 and 44 cover file naming and identity by path, edits,
  listing, errors, route persistence, duplicate names, Trash, docs, version checks and migration on read.
  22–24 check rename by original span for repeated names. The page must maintain its own identities across edits.
- 4–6, 8–9 concern workspace source tracking. Native files contain a snapshot. Imported source metadata
  appears in the omission report.
- 18, 20, 30 and 33 concern Bruno-generated IDs and cloning. Native files have no UID cache.
  29 is a separate sync operation which drops additional responses on the same endpoint. X4 retains every example.
- 35–43 exercise in-place YAML conversion and backup lifecycle. X4 never writes or deletes the YAML.
