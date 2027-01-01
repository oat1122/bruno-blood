Implemented all seven gaps on `feat/netgaps`. Changes are uncommitted.

**Verification passed for 180 requested tests, 51 supplemental tests, scoped type checking, lint and the CLI build.** The full workspace check remains blocked by 150 pre-existing desktop borrow errors. Its output matches untouched commit `6a8d6694` byte for byte.

### Results by ID

| ID | Implemented and how to reach it |
|---|---|
| 1 | Send an HTTP request to a server returning both framing headers. Chunked wins, the connection closes, and the timeline explains why in Thai. |
| 2 | `run --trust` saves lasting script changes to the selected environment or workspace environment. Handles `--env-file`, overrides, concurrent edits and secret exclusion. |
| 5 | HTTP responses use macOS CoreFoundation for the requested additional encodings. Unknown charset names produce a Thai warning in the response pane. |
| 9 | `run --http-version 1.1`, `2` or `auto`. |
| 16 | WebSocket automatically offers `permessage-deflate`. Supports fragmented messages, negotiated history, masking and a 64 MiB decoded limit. |
| 17 | A `setNextRequest` loop exits with code 3 and displays a stopped-run summary. |
| 18 | HTTP advertises `gzip, compress, deflate, br`. Added bounded LZW decoding and retained zstd decoding. |

### Plain GET performance

Localhost, reused connection, 2,000 requests, zero failures.

| Metric | Before | After |
|---|---:|---:|
| Median | 40.2 µs | 40.6 µs |
| p95 | 63.9 µs | 44.7 µs |

The benchmark used the repo’s send benchmark staged in scratch with current offline dependency declarations. The observed variation does not establish a speedup.

### Exact final output

``text
error: 150 definition(s) refused
ok: check
ok: 0 lint findings
ok listed=0 picked=180 executed=180 passed=180 failed=0 skipped=0 refused=0
ok listed=0 picked=51 executed=48 passed=51 failed=0 skipped=0 refused=0 cached=3
ok: built cli.main -> build/
``

Real CLI loop verification produced:

``text
✗ หยุดก่อนครบ  ใช้เวลา 490 ms
request    ผ่าน 0 จาก 10001  ข้าม 10001
หยุดรันเพราะ setNextRequest วนซ้ำเกิน 10,000 ครั้ง
exit=3
``

[Full command output and benchmark results](file://build/)

The two existing PAC tests required macOS proxy-service access outside the sandbox. Both passed on the final run.

### Public API changes

``blood
net.decode.native(content_type: str) -> Option<str>
net.decode.unknown(content_type: str) -> bool
net.r#loop.Transport.transcode(bytes: [u8], name: str) -> Option<str>
net.websocket.run(mut client: net.h1.Client, answer: net.websocket.Answer, keep_alive_ms: u64) -> net.websocket.End
``

Added `net.h1.Outcome.mixed`, `runner.batch.Summary.loop_limit` and `desktop.response.body.Ready.unknown`, all boolean fields.

### Review priorities and limitations

- **Review persistence and charset conversion first.** The original CLI has no separate persistence flag. I retained this app’s `--trust` gate and matched the window’s treatment of collection variables.
- Newly supported legacy encodings are converted before delivery. Hex and saved responses therefore contain BOM-marked UTF-8 for those conversions. This is documented in `docs/differences.md`.
- Changed the expected behavior in `review_tests.blood`, `response_tests.blood`, `attack_reuse_tests.blood`, WebSocket `handshake_tests.blood` and `wire_tests.blood`.
- Necessary integration changes extend into `pkg/net/websocket`, `pkg/net/loop`, `pkg/mac/tls`, `pkg/request/send`, `pkg/request/prepare` and the existing desktop response pane.
- No package manifest or `main.blood` changes. No new page or dialog. The existing pane was verified through its headless UI tests.

The coordinator should address the existing workspace-wide desktop check failure before marking the branch fully green.