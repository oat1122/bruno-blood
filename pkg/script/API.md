# script.engine and script.trace

Runs a person's Lua, each time in a VM of its own, and stops it at any moment. Knows no requests: `test`, `expect`, `req`, `res` and `bru` come in as modules.

```blood
// Once per app. `seed` from std.sys.Random. 512 MB for all scripts that run at the same time.
let template = script.engine.Template.new(modules, seed)?
let memory = script.engine.Memory.new()

// Once per text. Any thread may run it.
let login = script.engine.compile("login.lua", text)?

// Every run. `stop` is the flag that stops the request the script belongs to.
let how = script.engine.Run.new(stop, memory)
provide { script.engine.Host.Nothing, Vars(state), Answer(response) } {
    script.engine.run(template, login, how) catch { f => return script.trace.text(f, { name => source_of(name) }) }
}
```

- `run` drops what the script returns, `eval` gives its first value.
- `Failure`: `kind` (`Syntax` `Runtime` `Host` `Limit` `Cancelled`), `message`, `at` (script and line), `calls` that led there, and `value`, what the script gave to `error`. The lines are those of the person's script, never of a module. A table given to `error` speaks through its `message`.
- `Limits`, for a script together with those it runs inside itself: 1,000,000,000 `steps`, which is 2 to 4 seconds of work, and 1 MB `printed`. For each script: 128 MB of `memory`, 10,000 `calls` inside calls. The process may need up to 1.8 times the memory that is counted, for one script and for all together. `pcall` catches neither a limit nor a stop.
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

- The layer says what it needs (`needs { script.engine.Host, model.contract.ScriptSend }`), hands on the calls of other modules, and ends with `..`. In `provide`, `Host.Nothing` comes first, the others in any order.
- `Module.lua` turns the plain functions into what scripts see. It gets them as `...` and returns the global. It may return nothing and add to an earlier global instead: `lua: "bru.sendRequest = (...).send"`. Two modules cannot have the same name.
- Take everything that this Lua uses into locals at its top (`local host, pcall, type = ..., pcall, type`). A script may replace any global and any function of `string`, but only in its own VM.
- Say no with `refusal("no variable 'x'")`: the text alone, no file and no line. `pcall` catches it.
- Return `[.Nil]` where a script expects a value. `[]` is no value at all, and `tostring(f())` fails on it.
- A function that waits asks `c.run.stopped()` at least every 20 ms and then returns or fails, no matter with what. Raise the same flag for the connection that it waits for.
- To run another script inside, call `run` with `c.run.inside()` under a complete new `provide`: inside a layer `Host` means only the layers before it. At most 4 deep.
- `c.at` is the line of the script that called. `c.caught` is where the last error that `pcall` caught came from, so `test(name, fn)` can name the line that failed.
- What a module keeps outside the VM is not counted by any limit. Limit it there: the number of variables, of results, of printed lines.
- Nothing is freed while a script runs, so every value that a call returns counts until its end.
- Tables cross as their own entries, without metatable. Functions do not cross, and a table that contains itself is refused.
- `require(name)` runs the script that `Host.module` gives, once per run. Keep it compiled.

### What a function costs

Every run copies the template, so every function costs every run, used or not. A script may cost 25 µs and 100 KB. The engine takes 3 µs and 20 KB of that, which leaves room for about 150 host functions and 80 small Lua functions in all modules together.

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
