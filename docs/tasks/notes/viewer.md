Implemented the response pane on `feat/viewer`. Changes are uncommitted and ready for the coordinator.

**220 tests passed, zero failures, zero refusals.** Workspace check, lint and desktop release build passed. The native app completed 100 localhost sends with zero idle frames.

### Feature report

| ID | Implemented and accessible through |
|---|---|
| 05:73 | Format menu above the body — JSON, XML, HTML, JavaScript, plain text, Hex and Base64. Remembers choices per open request. |
| 05:74 | **กรอง** opens JSONPath filtering with formatted matches, hit count, error messages and cancellation. Copy and Save use filtered results. |
| 05:75 | Folding editor with **คัดลอกพาธ** and **คัดลอกค่า** at the caret. Malformed XML displays a line-number warning. |
| 05:76 | Added AVIF, BMP, TIFF, ICO and SVG signature detection. |
| 05:77–78 | **เปิดในแอปอื่น…** asks for confirmation with kind and size. Private temporary files, cleanup on exit and executable blocking. |
| 05:79 | Headers scroll through every row and restore position. Tested with 10,002 headers. |
| 05:82 | Trash icon clears the current response. |
| 05:83 / 6 | Unresolved-variable banner expands into a list and links to the relevant request section. Failed script results select their source line. |
| EX:18 | Large responses open immediately without a confirmation gate. |
| 05:80 | Timeline filters by request, script, redirect and sign-in. Expanded script calls link to their phase. |
| 14 | Save names follow Content-Disposition, URL filename and detected type, with directory components removed. |

### Measurements and verification

**50 MiB JSONPath filter** — median 9.690 ms, maximum 9.965 ms over five release runs.

Exact final command output:

``text
tools/blood.sh test apps/desktop/response/jsonpath --release --show-output

JSONPath bytes=52429031 hits=1 runs=5 median=9690 us max=9965 us
ok listed=0 picked=2 executed=2 passed=2 failed=0 skipped=0 refused=0

tools/blood.sh test apps/desktop/response --skip-tag slow

ok listed=0 picked=220 executed=220 passed=220 failed=0 skipped=0 refused=0

tools/blood.sh check --all-errors .

ok: check
``

Lint exited `0` with 19 advisory findings. Its final line was:

``text
pkg/widget/editor/tools/xml.blood:7:1: advice lint[unmarked_copy] (widget.editor.tools.Piece): `struct` holds only values that copy, and is not declared `@derive(Copy)` | fix: add `@derive(Copy)` if copying is intended; to keep it move-only, use `linear struct` (must be consumed) or list `widget.editor.tools.Piece` under `"affine"` in `blood-lint.json`
``

Release build and native localhost measurement:

``text
ok: built desktop.main -> build/

frame_us=586010 click_us=592788 footprint_bytes=59163968 wall_us=2051366 cpu_us=1064 idle_frames=0
send_to_drawn_ns p50=33427084 p95=41461417 max=42798084
localhost replies=100
``

### Review notes

- [Public APIs and signatures](apps/desktop/response/API.md) cover `inspect`, `interrupt`, `temporary`, `remove_previews`, JSONPath, body interpretation and editor navigation.
- [Intentional differences](docs/differences.md) document folding instead of a second tree, immediate large-response display, external previews and the supported JSONPath subset.
- Added and inspected **18 screenshots** across nine dark/light pairs, including [filter](docs/design/screens/response-viewer-filter-blood.png), [confirmation](docs/design/screens/response-viewer-open-blood_light.png), [headers](docs/design/screens/response-viewer-headers-blood.png) and [unresolved variables](docs/design/screens/response-viewer-missing-blood_light.png).
- Existing `flow_tests` and `handoff_tests` now assert scrolling beyond 500 headers, restoration and masking. `live_tests` handles the new worker jobs.
- Necessary changes outside the pane cover request-variable reporting, the timeline contract, editor navigation and reuse of the widget XML tokenizer. `package.blood` adds the native `fileURLWithPath:` selector. No dependency was added.

**Limitations:** JSONPath supports common selectors, positive slices and comparison predicates. Arbitrary JavaScript expressions are unsupported. XML validation is structural. Timeline navigation uses the recorded script phase. Image decoding depends on macOS ImageIO. External handoff confirmation and file permissions were tested without launching a third-party application.

**Review first:** `response/inspect.blood`, `response/external.blood`, `response/jsonpath/scan.blood` and `pkg/request/send/trip.blood`.