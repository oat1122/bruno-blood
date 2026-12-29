# W2 request verification

The [public signatures and shell changes](API.md) cover the request editor and its controls. The tests use a native host with local fixtures. The production shell still mounts the placeholder. Sending, cancelling and saving from the production window require the coordinator’s integration.

I compared all ten 640 × 550 captures with [the reference](../../../docs/design/look.jpg). The capture test checks that each tab settles with no more frames requested.

[Params](../../../docs/design/screens/request-params.png) · [Headers](../../../docs/design/screens/request-headers.png) · [Auth](../../../docs/design/screens/request-auth.png) · [Body](../../../docs/design/screens/request-body.png) · [Vars](../../../docs/design/screens/request-vars.png) · [Script](../../../docs/design/screens/request-script.png) · [Tests](../../../docs/design/screens/request-tests.png) · [Assert](../../../docs/design/screens/request-assert.png) · [Docs](../../../docs/design/screens/request-docs.png) · [Settings](../../../docs/design/screens/request-settings.png)

## Native tests

Exit code 0.

```sh
tools/blood.sh test apps/desktop/request/update_tests.blood apps/desktop/request/frame_tests.blood apps/desktop/request/auth/update_tests.blood apps/desktop/request/http/{address,body,layout,screens,tabs,update}_tests.blood apps/desktop/shell/flows_tests.blood pkg/widget/input/field_tests.blood pkg/widget/table/update_tests.blood pkg/widget/highlight/languages_tests.blood pkg/widget/control/field_tests.blood pkg/widget/editor/core/tint/tint_tests.blood --engine native
```

```text
ok listed=0 picked=50 executed=50 passed=50 failed=0 skipped=0 refused=0
```

## Workspace check

Exit code 0.

```sh
tools/blood.sh check
```

```text
ok: check
```

## Highlighting performance

Each iteration paints 64 lines and reuses the span buffer. XML and HTML share the markup grammar. The warm allocation test checks for zero additional heap allocations. A comparison with `main` needs an equivalent baseline. `git ls-tree -r --name-only main pkg/widget` returned the following entries.

```text
pkg/widget/package.blood
pkg/widget/widget.blood
```

## Release benchmark

Exit code 0.

```sh
tools/queue.sh alone tools/blood.sh bench -k widget.highlight --samples 12
```

```text
name                            median ns/iter  p95 ns/iter   MB/s  peak RSS
----------------------------------------------------------------------------
widget.highlight.bench_graphql           11662        15334  285.4   1.9 MiB
widget.highlight.bench_lua               10331        10407  303.6   1.9 MiB
widget.highlight.bench_markup           5591.7       5713.1  686.7   1.9 MiB
bench: 3 benchmarks (-O3)
```

## Workspace lint

Exit code 1.

```sh
tools/blood.sh lint
```

```text
apps/desktop/request/http/address.blood:28:1: warning lint[unwired_export] (desktop.request.http.address): `desktop.request.http.address` is public and tested, but no production code reaches it: built and never wired in | fix: call it from the path it replaces, or delete it and its tests
apps/desktop/request/http/view.blood:47:1: warning lint[unwired_export] (desktop.request.http.draw): `desktop.request.http.draw` is public and tested, but no production code reaches it: built and never wired in | fix: call it from the path it replaces, or delete it and its tests
apps/desktop/request/http/state.blood:66:1: warning lint[unwired_export] (desktop.request.http.initial): `desktop.request.http.initial` is public and tested, but no production code reaches it: built and never wired in | fix: call it from the path it replaces, or delete it and its tests
apps/desktop/request/http/update.blood:28:1: warning lint[unwired_export] (desktop.request.http.on): `desktop.request.http.on` is public and tested, but no production code reaches it: built and never wired in | fix: call it from the path it replaces, or delete it and its tests
apps/desktop/request/http/picker.blood:86:1: warning lint[unwired_export] (desktop.request.http.popup): `desktop.request.http.popup` is public and tested, but no production code reaches it: built and never wired in | fix: call it from the path it replaces, or delete it and its tests
apps/desktop/request/http/editor.blood:54:1: warning lint[unwired_export] (desktop.request.http.settle): `desktop.request.http.settle` is public and tested, but no production code reaches it: built and never wired in | fix: call it from the path it replaces, or delete it and its tests
pkg/model/id.blood:17:1: advice lint[unmarked_copy] (model.Ids): `struct` holds only values that copy, and is not declared `@derive(Copy)` | fix: add `@derive(Copy)` if copying is intended; to keep it move-only, use `linear struct` (must be consumed) or list `model.Ids` under `"affine"` in `blood-lint.json`
pkg/model/contract/files.blood:5:71: advice lint[error_other_variant] (model.contract.FileErrorKind): public failure enum `model.contract.FileErrorKind` defines a catch-all `Other` variant | fix: name each failure case explicitly, or wrap an existing error type so callers can match without a catch-all
pkg/model/contract/secrets.blood:17:44: advice lint[error_other_variant] (model.contract.SecretErrorKind): public failure enum `model.contract.SecretErrorKind` defines a catch-all `Other` variant | fix: name each failure case explicitly, or wrap an existing error type so callers can match without a catch-all
pkg/widget/editor/core/edit/doc.blood:119:5: advice lint[shadowed_param] (widget.editor.core.edit.Doc.compose): local binding `caret` shadows parameter `caret` in `widget.editor.core.edit.Doc.compose` | fix: rename the local binding so parameter `caret` remains unambiguous
pkg/widget/editor/core/rig_tests.blood:60:30: advice lint[shadowed_param] (widget.editor.core.hear): local binding `msg` shadows parameter `msg` in `widget.editor.core.hear` | fix: rename the local binding so parameter `msg` remains unambiguous
pkg/widget/editor/core/rig_tests.blood:61:35: advice lint[shadowed_param] (widget.editor.core.hear): local binding `msg` shadows parameter `msg` in `widget.editor.core.hear` | fix: rename the local binding so parameter `msg` remains unambiguous
pkg/widget/editor/core/pane/port.blood:34:1: advice lint[bool_param_flag] (widget.editor.core.pane.Port.fit): public function `widget.editor.core.pane.Port.fit` takes 2 `bool` parameters (bare `fn` without `priv` is public API); multiple boolean flags are easy to transpose at call sites | fix: group the flags into a named struct or an enum that makes invalid combinations unrepresentable, or move a same-namespace helper to a free `priv fn` (`priv fn` on a method is file-local)
pkg/widget/editor/core/tint/checks.blood:29:9: advice lint[while_push_grow] (widget.editor.core.tint.Checks.splice): `while c.states.len() ... { c.states.push(...) }` grows `c.states` one push at a time without an immediately preceding `reserve` | fix: reserve the extra elements before the loop (`if c.states.len() < need { c.states.reserve(need - c.states.len()); ... }`, using `bound + 1` for `<=` / `>=`), construct with `Vec.with_capacity(need)` or `Vec.filled(need, val)`, or for `Vec<u8>` guard `if need > c.states.len() { c.states.resize_u8(need, val) }` so it never shrinks
bench/server/reactor.blood:19:18: warning lint[silent_catch] (bench.server.accept): catch-all arm drops the failure: it neither fails again, reports it, nor returns an error value | fix: name the failures this arm expects, and let the rest propagate or report them
pkg/collection/edit/create.blood:40:1: advice lint[swappable_str_params] (collection.edit.create_folder): function `collection.edit.create_folder` takes 4 consecutive `str` parameters; adjacent strings are easy to transpose at call sites | fix: group related string arguments into a named struct or wrap distinct roles in newtypes
pkg/collection/edit/duplicate.blood:30:1: advice lint[swappable_str_params] (collection.edit.copy_document): function `collection.edit.copy_document` takes 4 consecutive `str` parameters; adjacent strings are easy to transpose at call sites | fix: group related string arguments into a named struct or wrap distinct roles in newtypes
pkg/collection/edit/duplicate.blood:49:21: advice lint[silent_try_discard] (collection.edit.duplicate_folder): discarded `try` result silently swallows any failure | fix: propagate with `?`, handle expected failures in `catch { ... }`, or log the error
pkg/collection/edit/duplicate.blood:55:1: advice lint[swappable_str_params] (collection.edit.fill_folder): function `collection.edit.fill_folder` takes 4 consecutive `str` parameters; adjacent strings are easy to transpose at call sites | fix: group related string arguments into a named struct or wrap distinct roles in newtypes
pkg/collection/edit/place.blood:119:31: advice lint[silent_try_discard] (collection.edit.move_as): discarded `try` result silently swallows any failure | fix: propagate with `?`, handle expected failures in `catch { ... }`, or log the error
pkg/collection/format/doc.blood:6:1: advice lint[large_copy_struct] (collection.format.Unit): `@derive(Copy)` struct `collection.format.Unit` is 76 bytes (limit 64 bytes) | fix: remove `Copy` from `@derive(...)` so values move instead of copying implicitly (parameters borrow by default), or allow `large_copy_struct` in blood-lint.json
pkg/collection/open/index.blood:77:1: advice lint[unmarked_copy] (collection.open.Reader): `struct` holds only values that copy, and is not declared `@derive(Copy)` | fix: add `@derive(Copy)` if copying is intended; to keep it move-only, use `linear struct` (must be consumed) or list `collection.open.Reader` under `"affine"` in `blood-lint.json`
pkg/widget/editor/core/rows/rows_tests.blood:19:9: advice lint[shadowed_param] (widget.editor.core.rows.walk): local binding `r` shadows parameter `r` in `widget.editor.core.rows.walk` | fix: rename the local binding so parameter `r` remains unambiguous
```
