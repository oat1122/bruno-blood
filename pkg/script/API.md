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

## Long-lived VMs (`script.engine.Session`)

`req.onFail(fn)` uses `run_keeping` / `resume` (`Parked`), while gRPC stream hooks keep one live VM per call and level via `script.engine.Session` so high-rate streams avoid cloning the template on every message while staying counted in `script.engine.Memory`.

```blood
pub linear struct script.engine.Session
pub fn script.engine.compile_for(name: str, source: str, how: Run) -> Script fails { Failure }
pub fn Session.open(template: Template, script: Script, how: Run) -> Session from {}
    needs { Host } fails { Failure }
pub fn Session.step(mut s: Session, trigger: Script, how: Run) needs { Host } fails { Failure }
pub fn Session.size(s: Session) -> u64
pub fn Session.close(move s: Session, memory: Memory)
```

- `Session.open` clones `template`, reserves its bytes in `how.memory`, executes the top-level `script` once, and freezes the VM into portable owned state while keeping its live bytes reserved in `how.memory`.
- `Session.step` thaws the VM, takes over its reservation under `how.stop` and `how.limits`, executes a pre-compiled trigger inside the live VM, collects garbage, and freezes back while updating the reservation in `how.memory`. Passing a fresh `Run` (e.g., `visit.stop` after user cancel) automatically switches the stop flag for `after_call_end`.
- Call `Session.close(move s, memory)` to return all reserved bytes to `memory` and drop the VM.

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
fn spelled(x: f64) -> str
```

- `decode` and `encode` convert host values. `at(text, [.Key("a"), .Index(0), .Key("c")])` selects one value without building the rest. Source indexes start at zero. Missing paths give `.None` and JSON null gives `.Some`. Duplicate names keep the last value in the first position.
- To expose JSON to Lua, return `script.value.results(text, .Some(c.run))?` in the host and use `json.wrap(host.body)` in the module. In a running script the equivalent is `json.value(host.body())`. The wrapper restores null identity and numeric metatables. It also joins pieces of deep trees across the VM's 512-level limit. Direct host calls and `engine.eval` still have that limit.
- Lua has `json.decode(text)`, `json.encode(value [, indent])`, `json.array(t)` and `null`. Arrays start at one. An unmarked empty table encodes as `{}`. A marked empty list encodes as `[]`. The marker is visible as the boolean key `true` in `pairs`. Boolean keys are reserved for the bridge. `nil` encodes as JSON null. Indentation is clamped to 0–10 spaces. A field of `null` cannot be read or written: `null.x` fails like a field of nil. `print` shows a table as JSON, unless its metatable has `__tostring`. One that JSON cannot hold, for a function or a cycle in it, looks as in Lua: `table: 0x…`.
- Objects retain field order. JSON containers may nest 1,000 deep. Errors from `json.encode` use paths such as `body.items[3].price`. Raw table entries are read without invoking user metamethods.
- `encode` writes an ordinary number as `JSON.stringify` does, and so does `spelled` for any finite one: the shortest digits that read back as the same double, `0` for negative zero, and an exponent only from 1e21 and below 1e-6.
- A number matching its double's shortest decimal is an ordinary Lua number, including negative zero. Its spelling can change, e.g. `1.00` becomes `1` and `1e-5` becomes `0.00001`. Other numbers keep their original bytes for `tostring` and encoding. Arithmetic produces an ordinary double. Two such boxed numbers compare by their nearest doubles. Lua 5.1 only dispatches comparison metamethods between tables. For comparison with a plain number use `x + 0 > 3` or `x + 0 == 3`. Direct mixed equality is false and mixed ordering raises an error.
- After `require("js")` a script gets the nearest double for these numbers too, as in JavaScript. What it decoded before that line keeps its digits.

Release measurements on Apple M4, 2026-12-31. Reproduce with `QUEUE_WAIT=600 tools/queue.sh alone tools/blood.sh test --release --show-output --tag slow pkg/script/value/speed_tests.blood`.

| Operation | Median | Range |
|---|---:|---:|
| Extra time per run with json installed | 1,017 ns | 855–1,976 ns |
| Extra heap allocation per run | 7,112 bytes | 7,112–7,112 bytes |
| `decode` 1,069,814 bytes | 2.743 ms | 2.716–3.517 ms |
| `encode` 1,069,814 bytes | 3.469 ms | 3.391–4.302 ms |
| `encode` 180,000 ordinary numbers, 1,489,641 bytes | 3.332 ms | 3.315–5.001 ms |
| `encode` 120,000 numbers from 1e16 or below 1e-4, 1,473,314 bytes | 3.960 ms | 3.927–4.098 ms |
| `at` last count in 10,695,815 bytes | 5.898 ms | 5.862–6.899 ms |

The module delta uses 21 alternating pairs of 500 fresh runs of `local x=1`. The other measurements cover the Blood functions, the numbers over 31 runs and the rest over 11 with synthetic product records. They exclude VM handover and the Lua walkers.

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

- `test(name, fn)` records completed calls in order. Assertion failures and ordinary errors both have status `Failed`. Only ordinary errors set `script_error`. The line comes from the caught error or the call to `test` on success. An assertion outside a test propagates to `script.trace.text`. Use `test.skip(name, fn)` to record a skipped test without invoking its function.
- A run that loaded `js` tests as JavaScript does. A promise that `fn` gives back is waited for. Names that every list, text or object has count as fields. Lengths compare as `==` does. What only fails in Lua, such as `1 + nil`, does not count as thrown.
- A failed assertion that a script catches is a table with `name`, `message`, `actual`, `expected` and `showDiff`, as far as chai fills them.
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
- `throw([substring])` checks a Lua error message. In a run that loaded `js` it also takes an error, `js.Error` or a class of the script, and a text behind it. Lua has no RegExp objects. `match` accepts a JavaScript pattern string, bare or delimited like `"/a.c/i"`. It is read as JavaScript reads it, by `script.ported.pattern`, and searched by `script.check.run` with `Matches`. A pattern that cannot be read that way fails the test and says why. Flags `i m s u` affect matching, `y` anchors the start, `d g` need no extra state for a single search. Missing values never match. `finds(raw, input)` tells other packages whether such a pattern finds something. `assert.*` is outside D4. See [additional assertions](expect/API.md) for `jsonSchema`, class, descriptor and change checks.

### Limits and cost

- At most 5,000 results per list. Result 5,001 ends the run with `Limit`. Names use at most 256 bytes, messages 1,024. Invalid UTF-8 becomes U+FFFD. Values in a message use up to 40 characters. Each report side is JSON from `script.value.encode` up to 1,024 bytes. Cycles, depth over 128 and over-budget trees use `"[truncated]"`. Unencodable values use `"[unserializable]"`. The checks themselves can compare 1,000 levels.
- Paths and patterns take up to 4,096 bytes, match input up to 1 MiB. Scripts that match at the same moment wait for their turn at the worker, first come first served. The wait is not counted, and a script can be stopped while it waits. A search of more than 250 ms, more than one second total spent matching in a layer, or a library that nobody serves for 60 s ends the run with `Limit`. The caller checks cancellation every 2 ms, also while it waits. The regex library has no cancellation callback, so a worker can finish a bounded search after the script returns. It holds its own input and reply channel, with no reference to the VM.
- Apple M4, release, 2026-12-31. Run `QUEUE_WAIT=600 tools/queue.sh alone tools/blood.sh test --release --show-output pkg/script/expect/*_tests.blood`. The benchmark uses 21 rounds of 500 fresh VMs after warmup. It alternates the unused module with the JSON-only baseline. Times for five passing checks include the VM and result list. They exclude compilation, JSON decoding and the worker lifetime.

| Operation | Median | Range |
|---|---:|---:|
| Additional time without calls | 462 ns | 369–542 ns |
| Additional heap without calls | 1,984 bytes | 1,984–1,984 bytes |
| One test with equal, True, a, least, below | 22.579 µs | 22.493–25.869 µs |
| One test with equal, property, a, False, Not.equal | 22.770 µs | 22.646–23.899 µs |

A test with a single everyday assertion takes 12.8 to 17.0 µs and 86,856 to 96,923 bytes, one with five fields 22.931 µs and
93,936 bytes. `cost_tests.blood` has 25 of the first kind and fails above 25 µs or 100,000 bytes. On a slower or busy machine,
or in a debug build, it allows as much more time as a script that only counts needs there.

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
- Before post-response scripts set `state.response` to `.Some(model.contract.Response)` under the lock. After `res.setBody`, the response holds the new bytes. `state.replacement` changes from `.Original` to `.Json`, `.Text`, `.Null` or `.Undefined`, and `state.undefined` holds which nulls a turned script gave as `undefined`. Turned scripts read those as `undefined` again, others as `null`. Text stays text even when it looks like JSON. Null and `nil` give an empty buffer. Size uses the current buffer and an HTTP/1.1 rendering of the head.
- Call with a dot. `req.url`, `method`, `timeout`, `headers` and `body` are writable. `req.getHeader` takes the very name only. `setHeader` and `deleteHeader` take the very name first and then one that differs only in letter case, which `setHeader` replaces. `req.headers` keeps names as they are written, also after the send. `headerList` and response lookup ignore case. Repeated response headers are comma-joined except `set-cookie`, which is a list. Lists, `idx`, successful `indexOf` and callback indices start at 1. A callback's optional context is its final argument.
- A request with a JSON media type has a parsed body when valid. Other bodies and raw writes use Lua byte strings. `req.setBody(t)` retains the table in this script. It is written as JSON, or for `application/x-www-form-urlencoded` as a form: a list of `{name=…, value=…}` pair by pair, any other table by its keys, where a list repeats its key and a table in it becomes `a[b]`. `Request.fields` is set then and `rows(text)` reads the pairs back. Every other type refuses a table, as raw writes do. `req.getBody({raw=true})` flushes edits. The HTTP compile/run pair also flushes body and header tables on return or a catchable error, preserving unchanged JSON bytes. It wraps the source without adding a line before it and restores the caught locations. Allow 40 bytes within the engine's source limit. A forced stop or VM limit skips the Lua exit hook. Already completed host calls survive.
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

## script.api.grpc

Exposes `bru.grpc.request`, `bru.grpc.response`, `GrpcMetadataList`, and `GrpcMessageList`, and overrides `bru.runRequest` to fail with `'bru.runRequest is not supported in gRPC scripts'`. Install after `script.value.module()`, `script.api.bru.module()`, and `script.api.net.module()` in gRPC VMs (without `req`/`res`).

```blood
pub const MAX_MESSAGES: u64 = 4096
pub const MAX_MESSAGE_BYTES: u64 = 16_777_216
pub service Mask default Mask.Open { fn screen(json: str) -> (str, bool) }
pub struct Message { data: str, timestamp: u64 = 0 }
pub fn Message.new(move data: str, timestamp: u64 = 0) -> Message
pub struct Request { url, method, method_type, auth_mode, proto_path, name, metadata, sent, pending }
pub fn Request.new() -> Request
pub struct Response { status_code, status_text, duration, metadata, trailers, received, current }
pub struct State { phase, request, response, saw_hidden, metadata_changed }
pub fn State.new(move request: Request = Request {}) -> State
pub fn State.push_sent(mut s: State, move msg: Message)
pub fn State.push_received(mut s: State, move msg: Message)
pub fn State.clear_masks(mut s: State)
pub fn module() -> script.engine.Module
pub fn library() -> Library fails { script.engine.Failure }
pub layer Grpc(state: view std.sync.Mutex<State>, lib: view Library): script.engine.Host
    needs { script.engine.Host, Mask }
pub fn method_type(kind: model.GrpcKind) -> str
pub fn auth_mode(mode: model.AuthMode) -> str
```

- `bru.grpc.request.metadata` is writable (`add`, `upsert`, `remove`, `clear`) only while `state.phase is .BeforeCallStart`; later hooks raise a read-only error. `add(key, value)` and `add({ key = ..., value = ... })` are both supported, matching Bruno's case-insensitive casing rules.
- `bru.grpc.response` is `nil` during `before_call_start` and `before_message_send`, and available in `after_message_receive` and `after_call_end`. `statusCode`, `statusText`, and `duration` are `nil` until `after_call_end`.
- `bru.grpc.request.messages` and `bru.grpc.response.messages` are read-only 1-based `GrpcMessageList` views (`get(i)` defaults to `1`, `idx(i)`, `all()`, `count()`, `find`, `filter`, `each`, `map`, `reduce`, `toJSON`). History is bounded by `MAX_MESSAGES` (4,096) and `MAX_MESSAGE_BYTES` (16 MiB) per direction.
- `Mask.screen` runs lazily outside the `State` mutex on first read of each message, allowing untrusted scripts to see valid veiled JSON without paying masking costs for unread messages.

## script.ported

The [JavaScript importer](../convert/js/lua/API.md) writes `local js = require("js")` only
when needed. Use the ordinary template for scripts with `Port.uses_js == false`.
Keep a second template for converted scripts that use the library. Include
`script.value.module()` and all other modules before `script.ported.module()`.
The order matters because setup captures `null`, `json`, the builtins and `bru.sleep`, and gives
scripts a `require` of their own. The Lua of a module that comes later would count as a script.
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
names go to the previous layer. `is_inherited(name)` tells the importer which names every
object, list, text or number of JavaScript has. The core operators and indexing are in the template.
Additional methods load by group on first use. Each VM has its own metadata, globals,
promise queue and timer list. The writer emits `js.flush()` when the queue needs draining.
`js.missing(reason)` raises the same text recorded on the import issue.

From `require("js")` on, a field of a number, a boolean or a text is nil in all of the VM, and
writing one does nothing, as in a JavaScript without `"use strict"`. `("abc")[1]` is a letter.
A field of nil or `null` still fails. A JSON number that a double cannot hold is rounded, as
JavaScript does. A VM that never loads `js` reads as Lua does, and `getmetatable(0)` tells them
apart. Handwritten lines in the same file, or in a file that it loads, read the new way too.
A script of another level has a VM of its own. The Lua of a module takes `jsHost`, which has the
same functions and changes nothing. It gets an error for `require("js")`.

`json.encode`, `req.setBody`, `res.setBody`, `bru.interpolate`, `bru.utils.minifyJson` and what sets a
variable write a table with values of `js` as `JSON.stringify` does: a date as its text, and nothing
where something is undefined. `print` shows them the same way. Looking for them costs about 0.25 us
for each field, so a table of 45,000 fields takes 26 ms instead of 14. `ported/leaving.blood` names them.

Mistakes fail as in JavaScript instead of giving nothing: `js.iter` and `js.spread` of what is
no list, `js.get` and `js.len` of null, an unknown method. A `catch` gets `js.caught(e)`: an error
of Lua or of a host becomes a `js.Error` with `name` and `message`, a thrown text stays a text.
What JavaScript would not mind, such as `nil + 1`, and `js.missing` are failures of the translation:
`js.ours(e)` is true for them, and `js.try` and promises let them through to the end of the test.
`js.waits(f)` is a test that runs until it calls `done`, and fails with what it gives to `done`.

`js.Date` reads ISO dates of any year, the form of HTTP headers and what `toString()` writes. It
gives an invalid date where every engine does, and stops with a reason at any other way to write
one, because engines differ there. So do `toLocaleString()` and its relatives.

JSON conversion uses `script.value`. Native helpers handle number formatting and parsing,
UTF-16, base64, large integers and regular expressions. A pattern has up to 4,096 bytes and
1 MiB of input. The match is synchronous. A stop cannot interrupt the matcher mid-call. See the
[J2 differences](../../docs/differences.md) for language and representation limits.

`script.ported.pattern` is for `js.RegExp` and for `match`. `translated(source, flags)` reads a
pattern by the rules of JavaScript, with or without `u`, and writes it for the PCRE matcher of
Blood. `Wrong` is what JavaScript refuses too, `Strange` what only this side cannot do.
`subject(text, flags)` is the text to search: a letter that JavaScript counts as two becomes two.
`joined` turns a piece of it back.

`ported/speed_tests.blood` compares 21 alternating rounds of 300 fresh VMs after warmup.
Numbers are the additional time and heap per run over a JSON-only template with a plain
local declaration. Compiling the templates and loading extra groups are separate costs.

Release medians on 2026-12-31 using
`tools/queue.sh alone tools/blood.sh test --release --show-output --tag slow pkg/script/ported/speed_tests.blood`.

| Additional work | Time | Heap |
|---|---:|---:|
| `require("js")` | 6.880 µs | 59,816 bytes |
| Require and check `js.truth(0)` | 7.130 µs | 60,120 bytes |
| Require and check `js.add(3,4)` | 8.025 µs | 60,880 bytes |
| Require and check `js.get({x=1},"x")` | 8.059 µs | 61,528 bytes |

## script.api.libs and script.schema

Install `script.api.libs.module() -> script.engine.Module` before `script.ported.module()` in the template for scripts using `require`. Build `script.api.libs.library() -> Library fails { script.engine.Failure }` once. Supply `script.api.libs.Runtime(lib, file.clone(), how)` over `script.engine.Host` and `script.api.libs.Source`. The runner provides both source operations. The validator loads through `script.expect.Tests`, which compiles `script.schema.library() -> script.engine.Script fails { script.engine.Failure }` once and handles pattern searches.

Use `local hash = require("hash")`. Each VM initializes a requested library once. Only an explicit `require("js")` changes field access. The [import contract](../convert/js/api/LIBRARIES.md) lists arguments and examples.

| Name | Lua calls |
|---|---|
| hash | `md5`, `sha1`, `sha224`, `sha256`, `sha384`, `sha512` take `(text [, format])`. The `hmac_` variants take `(text, key [, format])`. Formats are hex, raw and base64. |
| aes | `encrypt(text, passphrase)` and `decrypt(text, passphrase)` use CryptoJS salted AES-256-CBC. This legacy format has no authentication. |
| base64 | `encode(text [, "url"])` and `decode(text)` accept byte strings. |
| hex | `encode(text)` and `decode(text)` convert bytes and hexadecimal. |
| random | `bytes(count)` reads system randomness. |
| uuid | `v4()` and `nanoid([size])` use system randomness. |
| jwt | `sign(payload, key [, options] [, callback])`, `verify(token, key [, options] [, callback])` support HS256. `decode(token)` does no verification. |
| xml | `parse(text [, options] [, callback])` handles `explicitArray` and `trim`. DTDs and external entities are forbidden. |
| date | `format([pattern])` formats local wall time with moment tokens. |
| path | `join(...)`, `basename(path [, ending])`, `dirname(path)`, `extname(path)` use slash paths. |
| query | `parse(text [, between [, equals]])` and `write(table [, between [, equals]])` preserve repeated values. |
| lodash | `chunk(list, size)` and `capitalize(text)`. |
| schema | `validate(value, schema [, options])` and `compile(schema [, options])(value)` return booleans. `errors` and `error` hold all failures and the first failure, respectively, or nil. |

Bare file names start at the collection root. `./` and `../` start beside the caller. The extension defaults to `.lua`. Reads are limited to 100 attempts and 1 MiB per file. Random output and XML input are limited to 1 MiB, XML to 128 levels and 20,000 elements. SHA-256 accepts up to 16 MiB, other byte operations up to 2 MiB. A run can spend at most 64 MiB of host work, including 16 units per byte of Lua source.

Schema checks resolve references in the supplied document only. They support `coerceTypes`, `useDefaults`, `removeAdditional` and `validateFormats`. Changes affect the supplied table. Unknown keywords raise a compile error. Validation stops at 128 levels or 2,000 errors.
