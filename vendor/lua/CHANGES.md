# Changes to Blood's `lua`

From https://github.com/anomalyco/blood.git, `pkg/lua` at tag `v0.0.26`, commit `5e39bf1df33b6f948a10ad29dc8060682bf0233d`, MIT (`LICENSE`). `README.md`, `package.blood` and `lua_tests.blood` are as they came, and its 70 tests pass. `place_tests.blood` and `stop_tests.blood` test what follows. `diff -r` with the original shows every change.

## New

- **Lines.** `compile_named(src, name)` keeps the line of every op. `Vm.run_traced` fails with a `Fault`: kind, message, the value given to `error`, and the places from the failure outwards, 32 at most. `Host.call_at` and `Host.print_at` tell the host where the script is. Code compiled with an empty name keeps no lines and is never named; the call into it is.
- **Place and value apart.** The place is never written into the message or the value, so `pcall` gives back exactly what was thrown.
- **Stopping.** `Vm.watch(stop, pool)` ends a run with `ErrorKind.Cancelled` when `stop` is raised or its task is cancelled. It looks every 4,096 steps, and every 64 KB of text or 1,024 table entries inside native loops: patterns, `rep`, `concat`, `sort`, `format`, `tonumber`, hashing, comparing, growing a table.
- **Shared memory.** The VMs that `watch` the same `Pool` take their memory from it in pieces of 64 KB.
- **Smaller ones.** `Limits.max_output_bytes` for `print`. `Vm.register_require` with `Host.module`. `Vm.spent`.

## Different from the original on purpose

- `pcall` and `xpcall` do not catch `Cancelled`, as they do not catch `Limit`.
- The level of `error` picks the line that is blamed; it was ignored. Levels 0 and 1 are the same.
- A tail call leaves the line of its caller in the calls. Of several in a row only the last one does.
- Too many calls inside calls say `stack overflow: script exceeded maximum call depth`; it was `stack overflow`.
- `tonumber` refuses more than 64 KB of digits with a limit error, because reading them cannot be stopped.
- Text over 64 KB is hashed in blocks.
- A function costs 136 bytes of the memory limit instead of 80, plus 8 for each further line of named code.
- `Vm.set_limits` ends a `watch`. A watched `Vm` must not be cloned.

## Speed

Against the original, in a release build on an Apple M4: ordinary code within 6%, `find` `match` `gmatch` `gsub` 5 to 25% slower. That is the price of stopping inside them.
