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
- Other limits are the third argument: `Run.new(stop, memory, script.engine.Limits { steps: 1_000_000 })`. They hold for a script together with all that run inside it: 1,000,000,000 `steps`, which is 2 to 4 seconds of work, 128 MB of `memory` and 1 MB `printed`. Only the 10,000 `calls` inside calls are for each script.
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
- Lua has `json.decode(text)`, `json.encode(value [, indent])`, `json.array(t)` and `null`. Arrays start at one. An unmarked empty table encodes as `{}`. A marked empty list encodes as `[]`. The marker is visible as the boolean key `true` in `pairs`. Boolean keys are reserved for the bridge. `nil` encodes as JSON null. Indentation is clamped to 0–10 spaces.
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
