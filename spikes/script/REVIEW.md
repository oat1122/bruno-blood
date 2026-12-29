# S4 review — `9956b114`

| Claim | Result | Evidence |
|---|---|---|
| 1. Fresh, isolated clones | **TRUE** | 18.41 µs/script, 6.77 µs for cloning alone. All 13 paired probes and the overlapping two-thread test passed. Reuse leaked state. |
| 2. 1,000 scripts in 3.8 ms | **PARTLY** | Queued release rerun measured 4.067 ms normalized from 16,000 scripts. An actual 1,000-script batch took 4.627 ms median. |
| 3. Cancellation within 50 ms | **PARTLY** | Patched loop stopped in 11 µs, host wait in 12 µs. Pattern matching took 92.94 ms and returned the wrong error. |
| 4. Correct error lines | **PARTLY** | Ordinary runtime and host errors passed. Explicit assertions lose their location. Lexer errors duplicate the source prefix. |
| 5. JSON round trip | **PARTLY** | Nested nulls, arrays, objects and ordinary fractions passed. Large integers, precise decimals and valid NUL keys failed. |
| 6. Four upstream failures | **TRUE** | Reproduced 66/70 passing. Three message changes and one premature memory-limit failure. The latter does **not** demonstrate a limit bypass. Binary error payloads are also corrupted. |

Isolation probes covered captured counters, cached assertions, response upvalues, null sentinel, string/expect/res/global metatables, library replacements and weak-table declarations. Coroutine, load/loadstring and debug were absent. Weak semantics are unsupported.

### Remaining S4 requirements

- **Q1 partly** — host state and effects work, with two API defects below.
- **Q2–3 met** — localhost GET/POST and two nested runs passed.
- **Q4–6 partly/met** — see claims above. Step and memory limits produced explicit errors.
- **Q7 met for speed** — release timings below. Clone allocated 79 KiB/script across 559 allocations.
- **Q8 met** — 1,000,045 bytes took 10.85 ms and 29,479 KiB allocated. Parse plus one lookup took 0.44 ms. Lazy access is justified.

| Strategy | Single µs/script | Eight workers, 1,000 scripts |
|---|---:|---:|
| Fresh cached | 32.76 | 8.498 ms |
| Clone | 18.41 | 4.627 ms |
| Reuse | 7.79 | 2.122 ms |
| Clone + compile | 23.97 | 6.197 ms |

## Verdict — MUST FIX

Paths relative to `spikes/script/`. Each row identifies a failing review test.

| Location | Input → observed → required | Test |
|---|---|---|
| `lua_fork/vm.blood:895` | Eight `a*` repetitions against 3,000 `a`s → pattern limit after 92.94 ms → cancellation within 50 ms | `pattern` |
| `lua_fork/vm.blood:1699` | Line 3 `assert(false,'bad')` → `bad` → `run.lua:3: bad` | `assert line` |
| `lua_fork/parser.blood:1369` | Unfinished string → `run.lua:[string]:3` → `run.lua:3` | `lexer line` |
| `lua_fork/stdlib.blood:624` | Caught byte 255 → 189 → 255. A 100,000-byte payload prematurely exhausts 256 KiB | `binary error`, `caught payload budget` |
| `value.blood:41` | `9007199254740993` → `9007199254740992`; `0.1234567890123456789` → `0.12345678901234568`. Preserve both | `exact numbers` |
| `value.blood:96` | `[{"\u0000":1},{"\u0000":0}]` → `[[],null]` → original objects | `object key` |
| `prelude.blood:133` | `property('flag',false)` on `{flag=false}` → fail → pass | `false property` |
| `host.blood:102` | `bru.setVar('',1)` → accepted → throw | `empty variable name` |

**D1** should clone a pristine template, cache compiled chunks, enforce aggregate VM memory limits, poll inside long native operations, and keep source locations separate from binary error payloads. D2 needs collision-free markers and lossless numeric handling.

**Verification:** Existing spike tests passed 13/13. New review tests passed 6/15, with nine failures and zero refusals. Check passed. Lint exited 1 with seven warnings in existing files. Only test files changed. No commit.

Exact final output of `tools/blood.sh test spikes/script/clone_tests.blood`:

```text
ok listed=0 picked=2 executed=2 passed=2 failed=0 skipped=0 refused=0
```