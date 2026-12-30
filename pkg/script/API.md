# script.engine and script.trace

Runs a person's Lua, each time in a VM of its own, and stops it at any moment. Knows no requests: `test`, `expect`, `req`, `res` and `bru` come in as modules.

```blood
// Once per app. `seed` is a `u64` from std.sys.Random. 512 MB for all scripts that run at the same time.
let template = script.engine.Template.new(modules, seed)?
let memory = script.engine.Memory.new()

// Once per text. Any thread may run it.
let login = script.engine.compile("login.lua", text)?

// Every run. `stop` is the flag that stops the request the script belongs to.
let stop: std.sync.Atomic<bool> = std.sync.Atomic.new(false)
let how = script.engine.Run.new(stop, memory)
provide { script.engine.Host.Nothing, Vars(state), Answer(response) } {
    script.engine.run(template, login, how) catch { f => return script.trace.text(f, { name => source_of(name) }) }
}
```

- `run` drops what the script returns, `eval` gives its first value.
- `Failure`: `kind` (`Syntax` `Runtime` `Host` `Limit` `Cancelled`), `message`, `at` (script and line), `calls` that led there, and `value`, what the script gave to `error`. The lines are those of the person's script, never of a module. A table given to `error` speaks through its `message`.
- `stop.store(true, .Release)`, on any thread, ends a run as `Cancelled`, and so does cancelling the task that it runs in. The engine looks right before it calls the host, so no function, `print` or `require` reaches the host after that.
- Other limits are the third argument: `Run.new(stop, memory, script.engine.Limits { steps: 1_000_000 })`. They hold for a script together with all that run inside it: 1,000,000,000 `steps`, which is 2 to 4 seconds of work, 128 MB of `memory` and 1 MB `printed`. Only the 10,000 `calls` inside calls are for each script, and the 64 `native` ones of them that come out of `pcall`, `gsub`, `sort` and metamethods. Those take native stack, so a host that puts much between scripts inside each other lowers it.
- A limit or a stop ends the script, the one that it runs inside, and all others of that run. No `pcall` catches it.
- Running scripts hold at most 1.25 times the memory that is counted, alone or together. The worst that was measured, on an Apple M4, is 1.21 with 6 MB and 1.08 above 25 MB. What macOS may keep is counted too, so a script often holds much less than its limit. What macOS keeps of scripts that ended is not counted.
- `compile` reads 1 MB of text at most, and uses up to 128 MB for that. It stops as a run does: `compile(name, text, .Some(stop), .Some(memory))`. Without them it has a memory of its own, and only cancelling its task stops it. What it returns belongs to the caller and is not counted.
- Scripts have `string` `table` `math` `bit` and the base functions. There is no `load` `io` `os` `debug` `coroutine`, unless a module brings a table with that name.
- `script.trace.text` gives `login.lua:3: message`, the line between its neighbours, and the calls.

## Writing a module

A module is a name with functions, and a layer of `Host` that answers them. `doubles_tests.blood` has four.

```blood
pub fn module() -> script.engine.Module {
    script.engine.Module { name: "bru", functions: ["getVar", "setVar"] }
}

pub layer Vars(state: view std.sync.Mutex<State>): script.engine.Host needs { script.engine.Host } {
    fn call(c: script.engine.Call, args: [lua.Value]) -> Vec<lua.Value> fails { script.engine.Failure } {
        if c.module != "bru" { return script.engine.Host.call(c, args)? }
        ...
    }
    ..
}
```

- `c.module` and `c.function` say what the script called.
- The layer says what it needs (`needs { script.engine.Host, model.contract.ScriptSend }`), hands on the calls of other modules, and ends with `..`. In `provide`, `Host.Nothing` comes first, the others in any order.
- `Module.lua` turns the plain functions into what scripts see. It gets them as `...` and returns the global. It may return nothing and add to an earlier global instead: `lua: "bru.sendRequest = (...).send"`. Two modules cannot have the same name.
- Take everything that this Lua uses into locals at its top (`local host, pcall, type = ..., pcall, type`). A script may replace any global and any function of `string`, but only in its own VM.
- Say no with `refusal("no variable 'x'")`: the text alone, no file and no line. `pcall` catches it.
- Return `[.Nil]` where a script expects a value. `[]` is no value at all, and `tostring(f())` fails on it.
- A function that waits asks `c.run.stopped()` at least every 20 ms and then returns or fails, no matter with what. Raise the same flag for the connection that it waits for.
- `Host.print(line, at)` and `Host.module(name, at)` get the `Place` that called, and no run. A layer that waits or compiles there must hold the flag and the `Memory` itself.
- To run another script inside, call `run` with `c.run.inside()` under a complete new `provide`: inside a layer `Host` means only the layers before it. At most 4 deep. Hand on what it fails with. After a limit or a stop the calling script ends too, whatever the function returns.
- `c.at` is the line of the script that called. `c.caught` is where the last error that `pcall` caught came from, so `test(name, fn)` can name the line that failed.
- What a module keeps or copies outside the VM is not counted by any limit. Limit it there: the number and the size of variables, of results, of printed lines.
- Nothing is freed while a script runs, so every value that a call returns counts until its end.
- Tables cross as their own entries, without metatable, and one that contains itself is refused. A Lua function arrives as `lua.Value.Function`, which only says that it was one: nobody can call it, and giving it back to a script fails.
- `require(name)` runs the script that `Host.module` gives, once per run. Keep it compiled. `name` is exactly what the script wrote; one that is not UTF-8 or longer than 1,024 bytes fails without asking the host.

### What a function costs

Every run copies the template, so every function costs every run, used or not. A script may cost 25 µs and 100 KB. The engine takes 3 to 4 µs and 20 KB of that, which leaves room for about 150 host functions and 80 small Lua functions in all modules together.

| | Time | Memory |
|---|---|---|
| host function, in every run | 0.06 µs | 270 bytes |
| Lua function of one line in `Module.lua`, in every run | 0.11 µs | 500 bytes |
| the same in a library, only in runs that `require` it | 0.4 µs | 600 bytes |

Hand a host function to scripts as it is instead of wrapping it in Lua, and put what few scripts use behind `require`. `speed_tests.blood` measures all of this.

## For the ones who write D2, D4 and D7

The review of the spike found these. The engine cannot see them.

| Where | Must hold |
|---|---|
| D2 numbers | `[9007199254740993,0.1234567890123456789]` comes back from Lua as it went in |
| D2 keys | `[{"\u0000":1},{"\u0000":0}]` comes back as it went in. Mark `null` and `[]` with a key that JSON cannot have, such as `true` |
| D4 `false` | `expect(res.json()).to.have.property("flag", false)` passes for `{"flag":false}` |
| D7 names | `bru.setVar("", 1)` fails |

## Not here

A Lua function cannot be called after its script has ended, because the VM is gone. `req.onFail(fn)` and the hooks of gRPC need that.

## script.value

Install `script.value.module()` before modules that call `json.wrap`. Compile the library once with the template. The `Json` layer reserves `require("script.value")` for the conversion code, loaded on first use in each VM.

```blood
let template = script.engine.Template.new([script.value.module()], seed)?
let lib = script.value.library()?
provide { script.engine.Host.Nothing, script.value.Json(lib) } {
    script.engine.run(template, program, how)?
}
```

```blood
fn module() -> script.engine.Module
fn library() -> script.engine.Script fails { script.engine.Failure }
layer Json(lib: view script.engine.Script): script.engine.Host needs { script.engine.Host }
fn decode(text: [u8]) -> lua.Value fails { script.engine.Failure }
fn encode(value: lua.Value, root: str = "body", indent: u64 = 0) -> str fails { script.engine.Failure }
fn results(text: [u8], run: Option<script.engine.Run> = .None) -> Vec<lua.Value> fails { script.engine.Failure }
enum Step { Key(str), Index(u64) }
fn at(text: [u8], path: [Step]) -> Option<lua.Value> fails { script.engine.Failure }
```

- `decode` and `encode` convert host values. `at(text, [.Key("a"), .Index(0), .Key("c")])` selects one value without building the rest. Source indexes start at zero. Missing paths give `.None` and JSON null gives `.Some`. Duplicate names keep the last value in the first position.
- To expose JSON to Lua, return `script.value.results(text, .Some(c.run))?` in the host and use `json.wrap(host.body)` in the module. In a running script the equivalent is `json.value(host.body())`. The wrapper restores null identity and numeric metatables. It also joins pieces of deep trees across the VM's 512-level limit. Direct host calls and `engine.eval` still have that limit.
- Lua has `json.decode(text)`, `json.encode(value [, indent])`, `json.array(t)` and `null`. Arrays start at one. An unmarked empty table encodes as `{}`. A marked empty list encodes as `[]`. The marker is visible as the boolean key `true` in `pairs`. Boolean keys are reserved for the bridge. `nil` encodes as JSON null. Indentation is clamped to 0–10 spaces. A field of `null` cannot be read or written: `null.x` fails like a field of nil. `print` shows a table as JSON.
- Objects retain field order. JSON containers may nest 1,000 deep. Errors from `json.encode` use paths such as `body.items[3].price`. Raw table entries are read without invoking user metamethods.
- A number matching its double's shortest decimal is an ordinary Lua number, including negative zero. Its spelling can change, e.g. `1.00` becomes `1`. Other numbers keep their original bytes for `tostring` and encoding. Arithmetic produces an ordinary double. Two such boxed numbers compare by their nearest doubles. Lua 5.1 only dispatches comparison metamethods between tables. For comparison with a plain number use `x + 0 > 3` or `x + 0 == 3`. Direct mixed equality is false and mixed ordering raises an error.

Release measurements on Apple M4, 2026-12-30. Reproduce with `QUEUE_WAIT=600 tools/queue.sh alone tools/blood.sh test --release --show-output --tag slow pkg/script/value/speed_tests.blood`.

| Operation | Median | Range |
|---|---:|---:|
| Extra time per run with json installed | 678 ns | 498–2,379 ns |
| Extra heap allocation per run | 3,248 bytes | 3,248–3,248 bytes |
| `decode` 1,069,814 bytes | 2.704 ms | 2.671–3.850 ms |
| `encode` 1,069,814 bytes | 3.457 ms | 3.430–4.736 ms |
| `at` last count in 10,695,815 bytes | 5.789 ms | 5.735–7.378 ms |

The module delta uses 21 alternating pairs of 500 fresh runs of `local x=1`. The other measurements cover the Blood functions over 11 runs with synthetic product records. They exclude VM handover and the Lua walkers.

## script.expect

Install after `script.value.module()`. Compile both libraries once. Each run uses its own list and its own `Tests` layer.

```blood
fn module() -> script.engine.Module
fn library() -> Library fails { script.engine.Failure }
fn Library.serve(lib: Library)
fn Library.stop(lib: Library)
fn Library.release(move lib: Library)
layer Tests(lib: view Library, results: view std.sync.Mutex<Vec<model.contract.TestResult>>, phase: model.ScriptPhase): script.engine.Host needs { script.engine.Host }
```

```blood
let template = script.engine.Template.new([script.value.module(), script.expect.module()], seed)?
let json = script.value.library()?
let lib = script.expect.library()?
let rows = std.sync.Mutex.new(Vec.new<model.contract.TestResult>())
let ran = scope {
    let worker = fork { lib.serve() }
    let out = provide { script.engine.Host.Nothing, script.value.Json(json), script.expect.Tests(lib, rows, .Tests) } {
        try script.engine.run(template, program, how)
    }
    lib.stop()
    std.tasks.Task.join_ok(move worker)
    move out
}
lib.release()
let tests = rows.into_inner()
```

Keep the worker scope open across requests under `std.tasks.PoolTasks`. Shut it down only when the app exits. The example shows one run. Consume `tests` even if `ran` is an error. The first use loads `script.expect` via `require`. More complex comparisons and diagnostic messages load `script.expect.checks` on demand.

### Lua

```lua
test("status and body", function()
  expect(res.status, "status").to.equal(200)
  expect(res.json()).to.have.property("flag", false).And.be.False()
  expect(res.json()).to.have.jsonBody('items[0]["a.b"]', null)
end)
```

- `test(name, fn)` records completed calls in order. Assertion failures and ordinary errors both have status `Failed`. Only ordinary errors set `script_error`. The line comes from the caught error or the call to `test` on success. An assertion outside a test propagates to `script.trace.text`. Bruno's `test.js` has no `test.skip`.
- `expect(value [, message])`, `expect.fail([message])` and `expect.fail(actual, expected [, message])`. Every chain ends with a call. Lua reserves `not`, `and`, `true`, `false` and `nil`. Write `Not`, `And`, `True()`, `False()` and `Nil()`. Unknown words suggest the nearest spelling.

| Use | Words and aliases |
|---|---|
| Reading a chain | `to be been is that which And has have with at of same but does still also` |
| Modifiers | `Not deep own nested any all ordered itself` |
| Equality and kind | `equal equals eq eql eqls a an` |
| Values | `True False Null null Nil Undefined undefined ok exist exists empty NaN finite json` |
| Contents | `include includes contain contains key keys property ownProperty haveOwnProperty oneOf members jsonBody` |
| Length and order | `length lengthOf above gt greaterThan least gte greaterThanOrEqual below lt lessThan most lte lessThanOrEqual within closeTo approximately` |
| Text | `string startWith startsWith endWith endsWith match matches` |
| Functions | `satisfy satisfies throw throws Throw respondTo respondsTo` |

- `property` changes the subject. `own` ignores metatable lookup. `nested.property` and `jsonBody` read dotted and bracketed paths, including quoted keys. Assertion indices count from zero, Lua array access from one. `jsonBody()` checks for an object or list, one table checks deep equality, one path checks existence, and a path with a value checks deep equality there.
- `include` also modifies `keys`, `members` and `oneOf`. `have.all.keys` requires an exact set, `include.all.keys` allows extras, and `Not` inverts the selected condition. Both length words can precede order checks. String length counts UTF-16 units.
- `a("array")` recognizes dense lists and marked arrays. Plain `{}` is an object. `Nil` and `Undefined` mean Lua nil. `Null` means JSON null. `ok` uses JavaScript truthiness. Numeric comparisons use the nearest double for boxed numbers, as in `script.value`. Reports preserve their digits. Deep equality tracks pairs of tables to handle cycles.
- What chai refuses to compare fails, also behind `Not`: `empty`, `include` or a length of nil or a number, `property` of nil, `members` of no list, an order check of a text. So `expect(body.missing).to.Not.include("a")` does not pass.
- A table can say more about itself in its metatable, as the values of `script.ported` do. `__type` is the name for `a`. `__inside` is a function that gives what the table holds, for deep equality, or `true` if it equals only itself.
  Two values of the type `date` also have an order, by the first thing that they hold.
- `throw([substring])` checks a Lua error message. Lua has no JS error classes or RegExp objects. `match` accepts a JavaScript pattern string, bare or delimited like `"/a.c/i"`. It uses `script.check.run` with `Matches`. Flags `i m s` affect matching, `y` anchors the start, `d g u` need no extra state for a single UTF-8 search. Missing values never match. JS class assertions and `assert.*` are outside D4. `jsonSchema` belongs to D5.

### Limits and cost

- At most 5,000 results per list. Result 5,001 ends the run with `Limit`. Names use at most 256 bytes, messages 1,024. Invalid UTF-8 becomes U+FFFD. Values in a message use up to 40 characters. Each report side is JSON from `script.value.encode` up to 1,024 bytes. Cycles, depth over 128 and over-budget trees use `"[truncated]"`. Unencodable values use `"[unserializable]"`. The checks themselves can compare 1,000 levels.
- Paths and patterns take up to 4,096 bytes, match input up to 1 MiB. Scripts that match at the same moment wait for their turn at the worker, first come first served. The wait is not counted, and a script can be stopped while it waits. A search of more than 250 ms, more than one second total spent matching in a layer, or a library that nobody serves for 60 s ends the run with `Limit`. The caller checks cancellation every 2 ms, also while it waits. The regex library has no cancellation callback, so a worker can finish a bounded search after the script returns. It holds its own input and reply channel, with no reference to the VM.
- Apple M4, release, 2026-12-30. Run `QUEUE_WAIT=600 tools/queue.sh alone tools/blood.sh test --release --show-output pkg/script/expect/*_tests.blood`. The benchmark uses 21 rounds of 500 fresh VMs after warmup. It alternates the unused module with the JSON-only baseline. Times for five passing checks include the VM and result list. They exclude compilation, JSON decoding and the worker lifetime.

| Operation | Median | Range |
|---|---:|---:|
| Additional time without calls | 465 ns | 419–493 ns |
| Additional heap without calls | 2,432 bytes | 2,432–2,432 bytes |
| One test with equal, True, a, least, below | 20.453 µs | 20.299–21.054 µs |
| One test with equal, property, a, False, Not.equal | 20.412 µs | 20.283–20.839 µs |

Stopping during a backtracking search took 1,002 µs from raising the flag to return from the script in the same release run.

## script.api.http

```blood
fn modules() -> [script.engine.Module; 2]
fn Libraries.new() -> Libraries fails { script.engine.Failure }
fn State.new(move context: model.contract.ScriptContext, move request: Request = Request {}) -> State
layer Http(state: view std.sync.Mutex<State>, lib: view Libraries): script.engine.Host needs { script.engine.Host }
fn compile(name: str, source: str, how: script.engine.Run) -> script.engine.Script fails { script.engine.Failure }
struct Invocation { how: view script.engine.Run, state: view std.sync.Mutex<State> }
fn run(template: script.engine.Template, program: script.engine.Script, call: Invocation)
    needs { script.engine.Host } fails { script.engine.Failure }
```

D11 builds the template and libraries once, compiles each text once, and gives each request its own mutex. `how` is a normal engine run. Supply `std.tasks.Tasks` and a local `renderer` of type `script.api.bru.Interpolation` as described below. Use the same mutex for every phase. Take its contents back only after the last script, including on failure.

```blood
let h = script.api.http.modules()
let template = script.engine.Template.new([script.value.module(), h[0].clone(), h[1].clone(), script.api.bru.module()], seed)?
let lib = script.api.http.Libraries.new()?
let json = script.value.library()?
let program = script.api.http.compile(name, source, how)?
let state = std.sync.Mutex.new(script.api.http.State.new(move context, move request))
let result = provide { script.engine.Host.Nothing, script.value.Json(json),
    script.api.http.Http(state, lib), script.api.bru.Bru(state, renderer) } {
    try script.api.http.run(template, program, .{ how, state }) }
let after = std.sync.Mutex.into_inner(move state)
```

- `Request` carries `method` and `url` as text, `headers` and `path_params` as `Vec<model.Pair>`, `body` as `Vec<u8>`, `settings: model.Settings`, `auth: model.AuthMode`, `api_key_header` (empty for a query key) and `disable_json`. Pass the effective headers including disabled rows. Take the revised fields and `settings.omit_headers` before sending. The name, tags and execution mode come from `context`.
- Before post-response scripts set `state.response` to `.Some(model.contract.Response)` under the lock. After `res.setBody`, the response holds the new bytes. `state.replacement` changes from `.Original` to `.Json`, `.Text` or `.Null`. Text stays text even when it looks like JSON. Null gives an empty buffer. Size uses the current buffer and an HTTP/1.1 rendering of the head.
- Call with a dot. `req.url`, `method`, `timeout`, `headers` and `body` are writable. Request header methods match case exactly. `headerList` and response lookup ignore case. Repeated response headers are comma-joined except `set-cookie`, which is a list. Lists, `idx`, successful `indexOf` and callback indices start at 1. A callback's optional context is its final argument.
- A request with a JSON media type has a parsed body when valid. Other bodies and raw writes use Lua byte strings. `req.setBody(t)` retains the table in this script. `req.getBody({raw=true})` flushes edits. The HTTP compile/run pair also flushes body and header tables on return or a catchable error, preserving unchanged JSON bytes. It wraps the source without adding a line before it and restores the caught locations. Allow 40 bytes within the engine's source limit. A forced stop or VM limit skips the Lua exit hook. Already completed host calls survive.
- `res.body` and `res.getBody()` share one lazy value per VM until `res.setBody` replaces it. Only the setter replaces host bytes. `res("items[0].id")` uses zero-based source indices. It narrows indexed paths with validated cursors and calls `script.value.at` on the remaining path. Deep searches and projections pass only matches into Lua. A filter receives the selected input and can map it, keep it with `true`, or drop it with `false` or `nil`. Queries never populate the body cache.
- Script writes allow 512 header rows and 512 omitted names, 1 MiB combined, 1,024 bytes per name and 64 KiB per value. Names must be HTTP tokens. CR, LF and NUL are refused. URL and method limits are 64 KiB and 256 bytes. Body transfers, replacements and query input are capped at 16 MiB per body. Paths allow 4,096 bytes and 512 direct steps. Ordinary table arguments have the engine's 512-level bridge limit.

## script.api.bru

```blood
fn module() -> script.engine.Module
enum Format { Text, Json }
struct Filled { text: str, secrets: Vec<model.Secret> = [] }
struct Interpolation { fill: fn(model.contract.ScriptContext, str, Format) -> Result<Filled, script.engine.Failure> }
layer Bru(state: view std.sync.Mutex<script.api.http.State>, renderer: view Interpolation): script.engine.Host
    needs { script.engine.Host, std.tasks.Tasks }
```

- D11 constructs `script.api.bru.Interpolation { fill: fill }` on the worker. The function gets the current context under the request lock. Build a `request.vars.Scope` from its layers and call its cycle-bounded `render` once in the corresponding mode. Return the expanded text and all secret values used, including nested and expanded values. Do not re-enter the mutex. Only trusted requests may resolve secrets. Resolve `.Stored` to `.Unsaved` before use and supply permitted process variables in a `.Process` layer. D7 never reads the OS environment.
- `getVar` follows Global < Collection < Environment < Folder < Request < Oauth2 < Runtime < Prompt. A later peer wins. `hasVar`, `getAllVars` and the unqualified setters and deletions address Runtime. The four `getAll…Vars` return ordered, unexpanded copies. Process values are also literal. `bru.interpolate` accepts text or a JSON table. Numbers, null and empty lists use `script.value`. Names allow ASCII letters, digits, underscore, dot and hyphen. Empty sets fail.
- Read `state.context.layers` for the current variables and hand `state.outcome.changes` directly to batch. Entries are ordered `model.contract.VarChange` values. Text is unquoted, other values are JSON, null is `.Object` with text `null`, and deletion has `value: .None`. A setter that gets nil deletes. Environment, Global and Collection changes have `keep` set. `state.clears` records each delete-all as `Clear { level, keep, start, count }` with its zero-based range of individual deletions, even when empty. Leave disabled rows alone when saving.
- `outcome.next` is `.Following` until a script sets a name or explicitly supplies nil (`.Stop`). `skip` and `stop` are independent. Populate `outcome.tests` and `state.assertions` for the two result readers. Assertion `rhsExpr` and `rhsOperand` use the available `expected` text. Capture prints in a host layer and redact prints and failures with `state.secrets` before reporting. Direct secret reads, bulk reads and renderer disclosures accumulate there across failures.
- A new value that a script gives to a secret is an `.Unsaved` one in `outcome.changes`, hide it too. Redaction finds a secret where it stands whole, plain, percent-encoded, as JSON or in Base64. What a script makes out of one (reversed, cut in halves, hashed) cannot be recognised. Without trust `runner.pipeline` puts an answer into `state.response` in which the secrets are hidden already.
- New variables are limited to 4,096 rows across layers, 1,024 bytes per name, and 1 MiB per value. The journal holds at most 8,192 changes and clear markers and 8 MiB of names and values. Secret reads retain at most 4,096 distinct values totalling 8 MiB. Expanded text and bulk tables are limited to 8 MiB each. The pipeline owns the initial input and must bound expansion while producing it.
- `isSafeMode()` always returns true. Both minifiers are available. XML minification handles element whitespace, comments, CDATA and quoted attributes without resolving entities. `sleep` checks cancellation every 10 ms. `script.api.net` adds requests and cookies, and the OAuth credential functions can be attached by a later module in the same way. The remaining differences are listed in [differences.md](../../docs/differences.md).

Release measurements on Apple M4, 2026-12-30. Run `QUEUE_WAIT=600 tools/queue.sh alone tools/blood.sh test --release --show-output --tag slow pkg/script/api/bru/speed_tests.blood`. Eleven samples after warmup, with fresh VMs and all four globals installed. The write measures 500 new requests per sample, including creation and release of the mutex. The reads use existing synthetic response bytes and verify the selected value. Compilation is outside the measurements.

| Script | Median | Range |
|---|---:|---:|
| `bru.setVar("a", 1)` | 11.045 µs | 10.956–13.039 µs |
| `res.body.id` in 100,818 bytes | 0.919 ms | 0.915–1.096 ms |
| `res("items[0].id")` in 10,695,798 bytes | 14.519 ms | 14.356–16.377 ms |
| `res.getStatus()` on the same large response | 11.417 µs | 10.959–15.083 µs |
| Heap bytes allocated for the large path query | 70,160 | 70,160–70,160 |

## script.api.net

`bru.sendRequest`, `bru.runRequest`, `bru.cookies` and `bru.cookies.jar()`. What scripts write and get is in section D8 of [LIBRARIES.md](../convert/js/api/LIBRARIES.md).

```blood
pub fn script.api.net.module() -> script.engine.Module                 // after script.value.module() and script.api.bru.module()
pub fn script.api.net.library() -> Library fails { script.engine.Failure }   // once, beside the template
pub layer script.api.net.Net(state: view std.sync.Mutex<script.api.http.State>, lib: view Library): script.engine.Host
    needs { script.engine.Host, Errands }
pub service script.api.net.Errands { send, run, cookies, set_cookie, delete_cookies, clear_cookies }
pub enum script.api.net.Reply { Answered(model.contract.Response), Failed(model.contract.Failure), Skipped(str) }
pub struct script.api.net.Home { domain, path }                        // tells cookies with one name apart
pub struct script.api.net.Cookie { name, value, domain, path, secure, http_only, expires, max_age, same_site }
pub const script.api.net.UNTRUSTED: str                                // part of the error without trust
```

- Without `state.context.trusted` every call fails before `Errands` hears of it, and the message says how to allow it. This is the only place that checks.
- A failure of the kind `Host` from `Errands` goes to the callback, or is raised. `Limit` and `Cancelled` end the script, also behind a callback.
- `send` gets a complete `model.Request`: the address is encoded, the sign-in is Basic or none, and nothing in it is a template. An implementation must not fill in `{{`. An empty `url` for the cookies means the one of the script's own request.
- `run` gets the `Run` of the caller. Start the scripts of the inner request with `how.inside()`, so that they share its limits.
- A script reads at most 16 MiB of an answer and sends at most 16 MiB (`MAX_SENT`), because it has 128 MB for everything. `read` counts what the script holds. Files are counted by whoever sends, with everything between the parts. An error says how large the answer was. JSON of more than 1 MiB is decoded when the script first reads `data`.
- The two Lua libraries load when a script first uses them. A script that uses neither pays for one metatable.

## script.ported

The [JavaScript importer](../convert/js/lua/API.md) writes `local js = require("js")` only
when needed. Use the ordinary template for scripts with `Port.uses_js == false`.
Keep a second template for converted scripts that use the library. Include
`script.value.module()` and the application's `bru` module before `script.ported.module()`.
The order matters because setup captures `null`, `json`, the builtins and `bru.sleep`.
A direct delay can use `bru.sleep` even in the ordinary template.

```blood
fn module() -> script.engine.Module
fn library() -> Library fails { script.engine.Failure }
struct Inputs { now: fn() -> f64, random: fn() -> f64, zone: Option<fn(f64) -> f64> = .None }
layer Runtime(lib: view Library, inputs: view Inputs): script.engine.Host needs { script.engine.Host }
```

Compile both libraries once. Supply named functions returning UTC milliseconds since the
Unix epoch and a random number in [0, 1). Tests can supply fixed values. `zone` gives the
seconds that the clock on the wall is ahead of UTC at a time in milliseconds. `js.Date` reads
and shows local time with it. Without it that clock shows UTC. A layer that answers `now` and
`random` of `jsHost` itself has to answer `zone` too.

```blood
let lib = script.ported.library()?
let json = script.value.library()?
let inputs = script.ported.Inputs { now: clock_ms, random: fraction }
provide { script.engine.Host.Nothing, script.value.Json(json), script.ported.Runtime(lib, inputs) } {
    script.engine.run(template, program, how)?
}
```

Include the other application layers in that same `provide`. The runtime handles `jsHost`
and the module names `js` and `js.*` listed in `ported/module.blood`. All other calls and
names go to the previous layer. The core operators and indexing are in the template.
Additional methods load by group on first use. Each VM has its own metadata, globals,
promise queue and timer list. The writer emits `js.flush()` when the queue needs draining.
`js.missing(reason)` raises the same text recorded on the import issue.

Mistakes fail as in JavaScript instead of giving nothing: `js.iter` and `js.spread` of what is
no list, `js.get` and `js.len` of null, an unknown method. A `catch` gets `js.caught(e)`: an error
of Lua or of a host becomes a `js.Error` with `name` and `message`, a thrown text stays a text.
`js.waits(f)` is a test that runs until it calls `done`, and fails with what it gives to `done`.

JSON conversion uses `script.value`. Native helpers handle number formatting and parsing,
UTF-16, dates, base64, large integers and regular expressions. Patterns use the Blood
PCRE matcher with its search budget, a 4,096 byte pattern limit and 1 MiB of input.
The match is synchronous. A stop cannot interrupt the matcher mid-call. See the
[J2 differences](../../docs/differences.md) for language and representation limits.

`ported/speed_tests.blood` compares 21 alternating rounds of 300 fresh VMs after warmup.
Numbers are the additional time and heap per run over a JSON-only template with a plain
local declaration. Compiling the templates and loading extra groups are separate costs.

Release medians on 2026-12-30 using
`tools/queue.sh alone tools/blood.sh test --release --show-output pkg/convert/js/lua/*_tests.blood pkg/script/ported/*_tests.blood`.

| Additional work | Time | Heap |
|---|---:|---:|
| `require("js")` | 5.315 µs | 56,096 bytes |
| Require and check `js.truth(0)` | 5.060 µs | 56,800 bytes |
| Require and check `js.add(3,4)` | 5.869 µs | 57,352 bytes |
| Require and check `js.get({x=1},"x")` | 5.844 µs | 58,208 bytes |
