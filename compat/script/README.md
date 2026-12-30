# D18 · Bruno collection scripts

Run `tools/script.sh` from the repository root with the pinned offline Blood cache. It stages a disposable workspace here, checks with `--all-errors`, lints and runs only `checks/compare_tests.blood` with native Blood. It waits for the machine queue and retries exit 75. It needs no Bruno checkout or Node process.

## Inputs

Paths below are relative to `packages/bruno-tests/collection`. Each file in [hand](hand) mirrors one source path, with a one-line description and independent Lua phases. The test reads the original BRU text in [the pinned fixtures](../references/formats/packages/bruno-tests/collection) at `820a6da8d`, uses `convert.bru.read` for both jobs and calls `convert.js.api.turn(scripts, .Bruno)` for the second one. It also translates inherited collection and folder scripts and the nested request `ping`. Neither environment has script blocks. Both are read, and Prod is selected to match the collection's name checks. Process input is a fabricated `PROC_ENV_VAR=woof`.

The pinned inputs were compared byte for byte with the local original. Differences were the two sanitized environments, two excluded schema fixtures and the guarded URL example's synthetic authority. No script is executed by a JavaScript engine.

| Source | Files | Treatment |
| --- | ---: | --- |
| `scripting/` | 160 | Includes 11 folder definitions, of which `js/folder.bru` has script phases |
| `echo/` | 15 | Includes form, multipart, raw and parsed XML |
| `response-parsing/` | 19 | 18 use only declarative checks or no checks, one needs base64 |
| `asserts/` | 1 | Original assertion table with zero-based expressions |
| `environments/` | 2 | Configuration only |

### Exclusions

[excluded.txt](excluded.txt) enumerates 25 request paths. Append `.bru` to each. These are outside the comparison denominator.

| Paths | Reason |
| --- | --- |
| `echo/echo multipart scripting`, `scripting/npm modules/{external-lib-bru-req-res,fakerjs,jose}`, `scripting/inbuilt modules/cheerio/cheerio` | npm or unsupported third-party module |
| `scripting/api/res/jsonSchema`, `scripting/inbuilt modules/tv4/tv4`, `scripting/npm modules/ajv` | waits for D9/D5 · schema |
| `response-parsing/test binary response`, `scripting/node-builtins/{buffer,node-crypto,node-fs,node-path,node-querystring,web-crypto}` | waits for D9/D5 · base64, hex, random, path or query. Parts also require developer-only Node APIs |
| `scripting/inbuilt modules/{crypto-js/crypto-js-pre-request-script,crypto-utils/getRandomValues,crypto-utils/randomBytes,nanoid/nanoid,uuid/uuid,xml2js/xml2js}` | waits for D9/D5 · hash, random, UUID, XML. The two crypto-utils requests also load `scripting/inbuilt modules/utils.js` |
| `scripting/local modules/{additional context root,invalid and valid module imports,sum,sum (without js extn)}` | waits for D9/D5 · collection-local module loading, including the extra root |

The bundled axios POST is covered via D8's `bru.sendRequest`. The 12 remaining `node-builtins` requests retain their own safe-mode guards. Their developer-only test bodies cannot run in this sandbox. A trusted collection can use nested sends but still reports safe mode. A skip counts as matching control flow only.

## Test server and comparison

The test runs the real trusted runner pipeline in runner mode with an in-memory cookie jar and fake files for nested requests. It carries the writes from `setVar`, the folder/collection setup request and the numbered runner steps into their consumers. Other requests start independently. The two sides have separate state. They use the same server and serial client. The transport replaces authorities at dispatch on both outer and nested sends. Cookie-only domain strings never initiate connections.

Blood copies the fixture behavior of `/ping`, `/query`, the cookie redirect at `/api/mix`, and `/api/echo/{json,text,xml-raw,xml-parsed,bom-json-test,custom}`. The XML route covers the two supplied bodies. Stand-ins for the external endpoints reflect selected headers and the body at `/`, return 404 at `/invalid` and serve a synthetic 1 MiB JSON value at `/api/random/json`. Unmatched paths get 404. File uploads use a fabricated file called `bruno.png`.

The comparison includes ordered phase, test name, status, message, expected and actual values, script errors, declarative results, typed variable writes and deletions, runner actions, HTTP status, final body and captured HTTP/1.1 requests including nested calls. Source line numbers differ by construction. The multipart boundary is replaced on the wire. Console output and timing are outside equality. `ISSUE` lists converter diagnostics by file, including unreachable code. `BOTH` means the two sides failed alike. `DIFF` means the observations disagree.

## Results on `aabb2b6d`

`tools/script.sh` exits 1. The final assertion requires zero differences. The test prints every affected path before asserting. No package changes are included.

| Category | Count |
| --- | ---: |
| Eligible request files | 159 |
| With their own script, including 13 matching skips | 132 |
| Without their own script | 27 |
| Matched, including shared failures and matching skips | 155 (128 scripted, 27 plain) |
| Matched without a skip or reported failure | 126 |
| Matched skips | 13 (12 safe-mode guards and `scripting/api/bru/runner/2`) |
| Matched with a failure or unavailable assertion | 16 |
| Different | 4 (3 converter, 1 API, 0 remaining hand errors) |

There are 135 handwritten Lua files including the collection, the JS folder and nested ping. The two sides produced identical variable journals. They differ by three missing HTTP requests, seven missing named tests replaced by three pre-request errors, and two changed cookie test results. Test counts below include synthetic script error rows. Declarative counts include 15 unavailable checks.

### Four differences that fail the comparison

The first three paths are under `scripting/api/req/setBody/form-urlencoded/`. All three hand requests got 200 and the server saw `Content-Type: application/x-www-form-urlencoded`. All three turned scripts raised `a raw or non-JSON request body must be a string` **before sending**. There was no converter issue for any of them. J3 passes the table through to `req.setBody` in [hosts.blood](../../pkg/convert/js/api/hosts.blood). [D6](../../pkg/script/api/http/body.blood) deliberately takes bytes for non-JSON. The handwritten versions serialize the fields. The string control `string body.bru` agrees.

| File | Expected and hand observation | Converted observation |
| --- | --- | --- |
| `array body.bru` | Two checks pass for `empty=&null=&undefined=&zero=0&false=false&=empty_key&key=value1&name=bruno&key=value2` | Line 4 rejects the list of pairs. No wire request |
| `object body.bru` | Two checks pass for `key=value%20with%20spaces&name=bruno&array=test&array=value` | Line 2 rejects the object. No wire request |
| `content-type via setHeader.bru` | Request and response both equal `key=value&name=bruno`. The third check expects the lower-case key, which returns nil despite the correct wire header | Line 3 rejects the list after the header write. No wire request |
| `scripting/api/bru/cookies/clearScope.bru` | Both tests pass. After each clear the length of the empty list is 0 | Both tests fail with `expected nil to equal 0`. [D8 cookie_list](../../pkg/script/api/net/answer.blood) returns an unmarked empty table. Lua's length is zero but the JS runtime sees an object with no length. The same representation breaks two shared cases below |

### Sixteen shared failures

These files compare equal to each other. The expectations below come from the original tests. Each abbreviated path under `api/` starts with `scripting/` and ends in `.bru`.

| File | Expected | Observed on both sides |
| --- | --- | --- |
| `api/bru/runRequest` | Each of three ping invocations yields `pong`, `OK`, 200 | All yield null data, `The request was skipped by its own script.`, `skipped`. The nested [ping](hand/ping.lua) calls stopExecution and [the pipeline](../../pkg/runner/pipeline/passage.blood) treats it as a skip in runner mode |
| `api/req/headerList/disabled-headers` | Three disabled entries, request override once, enabled-only raw headers | Eight checks fail. The list has zero disabled entries. [put_sent](../../pkg/runner/pipeline/request.blood) rebuilds it from transmitted headers |
| `api/req/tags/nested/deep/dedupes-tag-shared-with-folder` | `nested, own-tag, req-api, deep` | `req-api, nested, deep, own-tag`. [context_of](../../pkg/runner/pipeline/context.blood) appends request tags last. The inheritance-only sibling passes |
| `api/bru/cookies/clear`, `api/bru/cookies/deleteCookies` | Empty array | Empty object `{}` after clearing or deleting. Same API cause as clearScope |
| `api/res/setBody/array`, `api/res/setBody/undefined` | Undefined in slot four and at the root respectively | Both read JSON null. [Response replacement](../../pkg/script/api/http/response.blood) collapses nil to null. A Lua nil hole cannot cross the JSON boundary, so the hand array sends the JSON null placeholder and still checks for undefined |
| `api/req/setHeaders` | Lower-case `content-type` returns `application/text` | nil. Wire has `Content-Type: application/text`. [Header defaults](../../pkg/request/prepare/headers.blood) change the casing and D6 looks up the key exactly |
| `scripting/js/data types - request vars.bru` | 15 checks on request JSON, including false, missing and null | All 15 report that `req.body.*` cannot yet be checked |
| `api/bru/isSafeMode` | false despite the title saying true | true by design even with trust |
| `api/req/getHost`, `api/req/getUrl`, `api/req/setUrl`, `api/res/getUrl` | Production host or its HTTPS ping URL | Loopback authority or its HTTP ping URL |
| `api/bru/cookies/setCookieHeader` | Echoed cookie contains `auth=token123` | nil. Cookie belongs to the public echo domain and cannot go to loopback |
| `echo/echo xml parsed.bru` | `world` is a one-element list | `world` is the string `bruno`, also seen in [the original reference](../README.md) |

This groups nine shared API or pipeline limitations, one safe-mode difference, five loopback effects and one original XML fixture mismatch. The header casing and safe-mode behavior are documented differences. The guarded Node bodies produced 61 conversion diagnostics in ten files, independent of the runtime counts. The comparison did not exercise a developer sandbox, external servers or real credentials.

### Reproduction notes

The first pass exposed two hand translation errors. The direct cookie deletion alias maps to Lua `remove`, and a sparse Lua array failed with `body: gap at list index 4`. Both are corrected without changing the checks. The server normalizes the boundary before reflecting multipart data, walks folder defaults from parent to child, and delays JSON echoes by 2 ms because the response timer reports whole milliseconds. The source's random-number inequality can fail by chance.

[Full terminal output](last-run.txt) includes the check, lint and native test. Use `tools/script.sh` to rerun it. The compiler's suggested rerun line refers to the temporary workspace, which has already been removed.
