# D18 · Bruno collection scripts

Run `tools/script.sh` from the repository root with the pinned offline Blood cache. It stages a disposable workspace here, checks with `--all-errors`, lints and runs `checks/crypto.blood` and `checks/compare_tests.blood` with native Blood. It waits for the machine queue and retries exit 75. It needs no Bruno checkout or Node process.

## Inputs

Paths below are relative to `packages/bruno-tests/collection`. Each file in [hand](hand) mirrors one source path, with a one-line description and independent Lua phases. The test reads the original BRU text in [the pinned fixtures](../references/formats/packages/bruno-tests/collection) at `820a6da8d`, uses `convert.bru.read` for both jobs and calls `convert.js.api.turn(scripts, .Bruno)` for the second one. It also translates inherited collection and folder scripts, the nested request `ping` and the two collection-local modules (`lib/constants.js` and `lib/math.js`, via `convert.js.api.turn_file`). Neither environment has script blocks. Both are read, and Prod is selected to match the collection's name checks. Process input is a fabricated `PROC_ENV_VAR=woof`.

The pinned inputs were compared byte for byte with the local original. Differences were the two sanitized environments, two excluded schema fixtures and the guarded URL example's synthetic authority. No script is executed by a JavaScript engine.

| Source | Files | Treatment |
| --- | ---: | --- |
| `scripting/` | 160 | Includes 11 folder definitions, of which `js/folder.bru` has script phases |
| `echo/` | 15 | Includes form, multipart, raw and parsed XML |
| `response-parsing/` | 19 | 18 use only declarative checks or no checks, one decodes base64 binary bytes |
| `asserts/` | 1 | Original assertion table with zero-based expressions |
| `environments/` | 2 | Configuration only |

### Exclusions

[excluded.txt](excluded.txt) enumerates 8 request paths with the reason beside each. Append `.bru` to each. These are outside the comparison denominator.

| Paths | Reason |
| --- | --- |
| `echo/echo multipart scripting` | requires `form-data` (not in script libraries) |
| `scripting/inbuilt modules/cheerio/cheerio` | requires `cheerio` (not in script libraries) |
| `scripting/inbuilt modules/crypto-utils/{getRandomValues,randomBytes}` | requires `Uint8Array` and `crypto.getRandomValues` / `node:util` `isUint8Array` (not in script libraries; no safe-mode guard) |
| `scripting/local modules/additional context root` | requires `additionalContextRoots` outside collection, directory `index.js`, and `faker` arguments |
| `scripting/npm modules/external-lib-bru-req-res` | requires external npm package |
| `scripting/npm modules/fakerjs` | requires `@faker-js/faker` npm package (non-deterministic random values on wire) |
| `scripting/npm modules/jose` | requires `jose` and `TextEncoder` (not in script libraries) |

The bundled axios POST is covered via D8's `bru.sendRequest`. The 18 `node-builtins` requests retain their own safe-mode guards (`node-querystring` converts with zero issues; 15 others report conversion diagnostics in their unreachable developer-only bodies). Their developer-only test bodies cannot run in this sandbox. A trusted collection can use nested sends but still reports safe mode. A skip counts as matching control flow only.

## Test server and comparison

The test runs the real trusted runner pipeline in runner mode with an in-memory cookie jar, fake files for nested requests and local modules, and a pure-Blood `ScriptCrypto` layer (`crypto.blood`: AES-256-CBC with PKCS7, HMAC-MD5 and a per-request resettable deterministic PRNG so `hand` and `turned` receive identical random bytes). It carries the writes from `setVar`, the folder/collection setup request and the numbered runner steps into their consumers. Other requests start independently. The two sides have separate state. They use the same server and serial client. The transport replaces authorities at dispatch on both outer and nested sends. Cookie-only domain strings never initiate connections.

Blood copies the fixture behavior of `/ping`, `/query`, the cookie redirect at `/api/mix`, and `/api/echo/{json,text,xml-raw,xml-parsed,bom-json-test,custom}`. The XML route covers the two supplied bodies. Stand-ins for the external endpoints reflect selected headers and the body at `/`, return 404 at `/invalid` and serve a synthetic 1 MiB JSON value at `/api/random/json`. Unmatched paths get 404. File uploads use a fabricated file called `bruno.png`.

The comparison includes ordered phase, test name, status, message, expected and actual values, script errors, declarative results, typed variable writes and deletions, runner actions, HTTP status, final body and captured HTTP/1.1 requests including nested calls. Source line numbers differ by construction. The multipart boundary is replaced on the wire. Console output and timing are outside equality. `ISSUE` lists converter diagnostics by file, including unreachable code. `BOTH` means the two sides failed alike. `DIFF` means the observations disagree.

## Results after `feat/lib-scripted`

`tools/script.sh` exits 0. The final assertion requires zero differences, and the test prints every affected path before asserting.

| Category | Count | Before (`fix/found`) |
| --- | ---: | ---: |
| Eligible request files | 176 | 159 |
| With their own script, including 19 matching skips | 149 | 132 |
| Without their own script | 27 | 27 |
| Matched, including shared failures and matching skips | 176 | 159 |
| Matched without a skip or reported failure | 150 | 139 |
| Matched skips (18 safe-mode guards and `scripting/api/bru/runner/2`) | 19 | 13 |
| Matched with a failure | 7 | 7 |
| Different | 0 | 0 |
| Tests, by hand / turned | 353 / 353 | 269 / 269 |
| Declarative checks, by hand / turned | 169 / 169 | 164 / 164 |
| HTTP requests, by hand / turned | 170 / 170 | 159 / 159 |

There are 154 handwritten Lua files including the collection, the JS folder, nested ping and the two local modules (`lib/constants.lua`, `lib/math.lua`). No declarative check is unavailable any more.

### Seven shared failures

These files compare equal to each other. The expectations below come from the original tests. Each abbreviated path under `api/` starts with `scripting/` and ends in `.bru`.

| File | Expected | Observed on both sides | Reason |
| --- | --- | --- | --- |
| `api/req/getHost`, `api/req/getUrl`, `api/req/setUrl`, `api/res/getUrl` | Production host or its HTTPS ping URL | Loopback authority or its HTTP ping URL | Loopback server |
| `api/bru/cookies/setCookieHeader` | Echoed cookie contains `auth=token123` | nil | Loopback server. The cookie belongs to the public echo domain |
| `api/bru/isSafeMode` | false despite the title saying true | true | Safe mode, by design even with trust |
| `echo/echo xml parsed.bru` | `world` is a one-element list | `world` is the string `bruno` | XML fixture, also seen in [the original reference](../README.md) |

The guarded Node bodies produced 96 conversion diagnostics in 15 files (`node-querystring` converts with zero issues), independent of the runtime counts. The comparison did not exercise a developer sandbox, external servers or real credentials.

### What changed in the hand scripts

The three scripts under `api/req/setBody/form-urlencoded/` give `req.setBody` a table instead of text that they wrote themselves. `api/res/setBody/array` checks slot four for null, because a Lua list cannot hold nil and the script sends null there.

### Reproduction notes

The first pass exposed two hand translation errors. The direct cookie deletion alias maps to Lua `remove`, and a sparse Lua array failed with `body: gap at list index 4`. Both are corrected without changing the checks. The server normalizes the boundary before reflecting multipart data, walks folder defaults from parent to child, and delays JSON echoes by 2 ms because the response timer reports whole milliseconds. The source's random-number inequality can fail by chance.

[Full terminal output](last-run.txt) includes the check, lint and native test. Use `tools/script.sh` to rerun it. The compiler's suggested rerun line refers to the temporary workspace, which has already been removed.
