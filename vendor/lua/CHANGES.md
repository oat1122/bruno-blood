# Changes to Blood's `lua`

From https://github.com/anomalyco/blood.git, `pkg/lua` at tag `v0.0.26`, commit `5e39bf1df33b6f948a10ad29dc8060682bf0233d`, MIT (`LICENSE`). `README.md`, `package.blood` and `lua_tests.blood` are as they came, and its 70 tests pass. The other six test files test what follows. `diff -r` with the original shows every change.

New files: `pool.blood`, what VMs share. `watch.blood`, how a VM takes part in that. `blocks.blood`, how much memory a block is. `paged.blood` and `large.blood`, the blocks above 32 KB and above 2 MB, which VMs take over from each other. `handover.blood`, what a VM and its host give to each other.

## New

- **Lines.** `compile_named(src, name)` keeps the line of every op. `Vm.run_traced` fails with a `Fault`: kind, message, the value given to `error`, and the places from the failure outwards, 32 at most. `Host.call_at` and `Host.print_at` tell the host where the script is. Code compiled with an empty name keeps no lines and is never named; the call into it is.
- **Place and value apart.** The place is never written into the message or the value, so `pcall` gives back exactly what was thrown. When a limit keeps the value from being handed out, the failure is that limit.
- **Stopping.** `Vm.watch(stop, pool)` ends a run with `ErrorKind.Cancelled` when `stop` is raised or its task is cancelled. The VM looks right before it calls the host, every 4,096 steps, and every 64 KB of text or 1,024 table entries inside native loops: patterns, `rep`, `concat`, `sort`, `format`, `tonumber`, hashing, comparing, copying, growing a table.
- **Shared limits.** `Pool.new(bytes)` is memory for all VMs that `watch` it. `Pool.tree(limits)`, given to `Vm.watch` as well, is for a script and all that run inside it: they take their steps, printed bytes and memory from it while they run. `Pool.end` ends them all.
- **Memory that is there.** A watched VM counts the blocks that the allocator needs, each before it is allocated, besides what the original counts. A block that is given back stays counted and serves the next one of its size. One above 32 KB may serve any VM of the same pool, which then counts it as large as it is. Up to 2 MB it counts once more when it is first used again, because macOS may keep one for each cluster of cores, and an M4 has two. A VM that is not watched counts as the original does.
- **Compiling.** `compile_named` takes `limits`, `stop`, and a `pool` for the memory that it needs until it is done. It looks at `stop` before it starts, every 64 KB of text and every 4,096 tokens.
- **Fields of numbers and booleans.** `setmetatable(0, mt)` in a library, which is code compiled with an empty name, gives all numbers and booleans of the VM one metatable; `__index` and `__newindex` are what it is for. A script with a name gets the same error as before, also through a function that it hands to a library. A VM where no library does this has none, and reads and writes there fail as in the original. `Vm.clone` takes it along.
- **Smaller ones.** `Limits.max_host_depth`: calls from `gsub`, `sort`, `pcall` and the like back into Lua, up to the 64 of the original. `Limits.max_output_bytes` for `print`: the bytes that the host gets, and one for the line break. `Vm.register_require` with `Host.module`. `Vm.size`.

## Different from the original on purpose

- `pcall` and `xpcall` do not catch `Cancelled`, as they do not catch `Limit`.
- The level of `error` picks the line that is blamed; it was ignored. Levels 0 and 1 are the same.
- A tail call leaves the line of its caller in the calls. Of several in a row only the last one does.
- Too many calls inside calls say `stack overflow: script exceeded maximum call depth`; it was `stack overflow`.
- A number of more than 64 KB of digits is a limit error, in `tonumber` and in a script, because reading it cannot be stopped.
- `require` takes names of UTF-8 up to 1,024 bytes, and gives them to the host as they are.
- Text over 64 KB is hashed in blocks.
- A function costs 136 bytes of the memory limit instead of 80, plus 8 for each further line of named code. The name of a script counts once.
- A watched VM does not keep what it printed for `Vm.take_output`.
- `Vm.set_limits` ends a `watch`. A watched `Vm` must not be cloned.

## Speed

Against the original, in a release build on an Apple M4, watched or not: ordinary code within 7%, making text and functions up to 14% slower, `find` `match` `gmatch` `gsub` 20 to 33% slower. That is the price of stopping inside them and of counting blocks.
