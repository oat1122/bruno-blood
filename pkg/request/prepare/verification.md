# W2 preparation checks

The release test below holds both compile slots. The median of the two middle samples is 153,292 ns per 10,000 plain fields, or 15.3292 ns per field. The observed range is 15.3209–16.4292 ns per field. The allocation assertion covers each loop. No matching B1 entry exists on main for profile comparison.

```text
$ tools/queue.sh alone tools/blood.sh test pkg/request/{vars,prepare,auth/basic,fake}/*_tests.blood pkg/net/decode/*_tests.blood --release --show-output
query-v2 test scope=reaching release=true
request.fake.all 118 mock and two time variables resolve (depth 0, Direct) release
  pass cases=8
request.vars.placeholder free throughput (depth 0, Direct) release
  pass cases=1
B1 ns/10000 plain fields, 0 heap allocations: [153209, 153250, 153291, 153291, 153292, 153292, 153375, 153375, 162917, 164292]

ok listed=0 picked=29 executed=29 passed=29 failed=0 skipped=0 refused=0

$ tools/blood.sh test pkg/request/{vars,prepare,auth/basic,fake}/*_tests.blood pkg/net/decode/*_tests.blood
query-v2 test scope=reaching
request.fake.all 118 mock and two time variables resolve (depth 0, Direct) native
  pass cases=8
ok listed=0 picked=29 executed=24 passed=29 failed=0 skipped=0 refused=0 cached=5

$ tools/blood.sh lint pkg/request/{vars,prepare,auth/basic,fake}/*.blood pkg/net/decode/*.blood
ok: 0 lint findings
```

Workspace check passed. Workspace lint exited 1. The warning is in bench/server, outside W2.

```text
$ tools/blood.sh check && tools/blood.sh lint
ok: check
apps/desktop/main.blood:3:1: advice lint[unmarked_copy] (desktop.State): `struct` holds only values that copy, and is not declared `@derive(Copy)` | fix: add `@derive(Copy)` if copying is intended; to keep it move-only, use `linear struct` (must be consumed) or list `desktop.State` under `"affine"` in `blood-lint.json`
pkg/model/id.blood:17:1: advice lint[unmarked_copy] (model.Ids): `struct` holds only values that copy, and is not declared `@derive(Copy)` | fix: add `@derive(Copy)` if copying is intended; to keep it move-only, use `linear struct` (must be consumed) or list `model.Ids` under `"affine"` in `blood-lint.json`
pkg/model/contract/files.blood:5:71: advice lint[error_other_variant] (model.contract.FileErrorKind): public failure enum `model.contract.FileErrorKind` defines a catch-all `Other` variant | fix: name each failure case explicitly, or wrap an existing error type so callers can match without a catch-all
pkg/model/contract/load.blood:26:1: advice lint[large_copy_struct] (model.contract.LoadSecond): `@derive(Copy)` struct `model.contract.LoadSecond` is 80 bytes (limit 64 bytes) | fix: remove `Copy` from `@derive(...)` so values move instead of copying implicitly (parameters borrow by default), or allow `large_copy_struct` in blood-lint.json
pkg/model/contract/secrets.blood:17:44: advice lint[error_other_variant] (model.contract.SecretErrorKind): public failure enum `model.contract.SecretErrorKind` defines a catch-all `Other` variant | fix: name each failure case explicitly, or wrap an existing error type so callers can match without a catch-all
bench/server/reactor.blood:19:18: warning lint[silent_catch] (bench.server.accept): catch-all arm drops the failure: it neither fails again, reports it, nor returns an error value | fix: name the failures this arm expects, and let the rest propagate or report them
```

The tests use local data. Live Bruno route tests, the HTTP/2 Digest server and full wire replay were not run. Those need coordinator coverage. The Digest test uses an HTTP/2 response head. No packages were added or downloaded.
