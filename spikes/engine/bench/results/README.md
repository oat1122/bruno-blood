# S7 measurements · 2026-12-29

Apple M4, 10 cores, macOS 27.0 build 26A428, Blood 0.0.26 at `--opt 3`, oha 1.17.0. The fixture is `bench.server.main` with four workers, GET /fast over loopback HTTP/1.1 keep-alive, status 200 and an 11-byte JSON response. [Reproduction and accounting](../README.md) · [Worker and transport](../../README.md).

## V8

Each entry is the median [minimum–maximum] across ten runs of three seconds plus drain. Each adjacent oha/engine pair of rows comes from its own interleaved batch. The primary comparisons use the same number of workers on both clients, first one, then two. The 1/10 setting at 50 connections is supplemental. Rates use verified successes. CPU is user plus system time per success. Switches are totals per process. MB are decimal peak physical footprint. Both clients report their own p50 and p99. The histogram runs throughout.

V8 requires engine/oha throughput ≥0.90, CPU per response ≤1.20 and peak memory ≤1.50. Ratios use unrounded medians.

| Conns | Client | Workers | Runs | Req/s | CPU µs/req | Switches | Peak MB | p50 µs | p99 µs | Client cores | Server cores |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 50 | oha | 1 | 10 | 267505 [241959–277436] | 3.841 [3.737–4.145] | 9866 [2370–22396] | 241.968 [226.444–275.268] | 194.4 [190–200] | 382.8 [291.5–617.5] | 1.03 [1–1.04] | 1.07 [1.02–1.18] |
| 50 | engine | 1 | 10 | 344161 [305666–367117] | 2.815 [2.649–3.033] | 15307.5 [11126–26717] | 1.934 [1.934–1.95] | 113.9 [111.1–117.8] | 398.3 [335.9–544.8] | 0.97 [0.93–0.98] | 1.63 [1.51–1.73] |
| 50 | oha | 10 | 10 | 214227 [211175–216352] | 21.443 [17.394–21.558] | 818343 [701646–837771] | 215.778 [190.334–223.134] | 220.3 [189.2–230.2] | 493 [384–1261.8] | 4.58 [3.72–4.66] | 2.61 [2.24–2.68] |
| 50 | engine | 1 | 10 | 371342 [300543–391290] | 2.647 [2.546–3.043] | 8296 [3003–32586] | 1.934 [1.917–1.95] | 113.2 [110.1–117.8] | 314.4 [278.5–573.4] | 0.99 [0.91–1] | 1.64 [1.48–1.77] |
| 50 | oha | 2 | 10 | 210429 [179268–231637] | 9.08 [8.449–10.213] | 35742 [24282–50969] | 202.695 [189.482–223.462] | 211.3 [191.8–263.6] | 487.2 [462.9–748.5] | 1.93 [1.83–1.97] | 2.35 [1.64–2.76] |
| 50 | engine | 2 | 10 | 230182 [205536–239423] | 8.263 [8.032–8.534] | 23644.5 [9205–46866] | 2.433 [2.425–2.458] | 202.8 [190.5–209.9] | 492.5 [426–688.1] | 1.9 [1.69–1.98] | 2.84 [2.19–3.25] |
| 500 | oha | 1 | 10 | 251916 [170613–265664] | 4.081 [3.891–5.66] | 6454 [3534–38621] | 203.187 [172.967–216.483] | 1882.6 [1836.4–2491.6] | 3709.9 [2639–9795.4] | 1.03 [0.97–1.03] | 0.89 [0.8–1] |
| 500 | engine | 1 | 10 | 369053 [310225–381251] | 2.667 [2.597–3.101] | 8258 [4663–27107] | 7.422 [7.406–7.439] | 1261.6 [1245.2–1466.4] | 2400.3 [2064.4–4325.4] | 0.98 [0.94–0.99] | 1.63 [1.42–1.81] |
| 500 | oha | 2 | 10 | 255732 [247347–267024] | 7.86 [7.558–8.084] | 13804 [9113–18316] | 234.087 [215.074–294.126] | 1875.4 [1821.7–1898.5] | 3016.2 [2763.8–3387] | 2.01 [2–2.02] | 2.67 [2.56–2.85] |
| 500 | engine | 2 | 10 | 254066 [248800–258105] | 7.731 [7.623–7.921] | 10916.5 [9497–19446] | 7.709 [7.701–7.832] | 1900.5 [1826.8–1982.5] | 3932.2 [2703.4–4292.6] | 1.97 [1.94–1.97] | 3.11 [2.92–3.21] |

| Conns | Ratio | Workers | Req/s | CPU/req | Peak | V8 |
|---:|---|---|---:|---:|---:|---|
| 50 | engine/oha | 1/1 | 1.287 | 0.733 | 0.008 | PASS |
| 50 | engine/oha | 1/10 | 1.733 | 0.123 | 0.009 | PASS |
| 50 | engine/oha | 2/2 | 1.094 | 0.91 | 0.012 | PASS |
| 500 | engine/oha | 1/1 | 1.465 | 0.654 | 0.037 | PASS |
| 500 | engine/oha | 2/2 | 0.993 | 0.984 | 0.033 | PASS |

```jsonl
{"client":"engine","runs":50,"success":46273661,"server":46273661,"warm":46202657,"allocs":0,"errors":0,"timeouts":0,"cancelled":0,"largestObservedBatchAt500":27}
{"client":"oha","runs":50,"success":35603222,"server":35603222,"largestObservedBatchAt500":26}
```

One engine worker was fastest at both connection counts. At 500 with two workers, throughput was 0.7% below oha and p99 rose to 3.93 ms against 3.02 ms. At 50 the engine's p99 also exceeded oha's with equal worker counts. Latency has no V8 threshold.

### Validity and exclusions

- **No valid ten-worker oha result at 500.** In [two failed startup attempts](startup.txt), observed socket counts jumped by 104 and 184 even after reducing the pause trigger from 24 to four. The counter cannot distinguish simultaneous connects from several waves between samples. The first attempt stopped the batch during the third pair. Neither attempt contributes to V8. The launcher now refuses this combination before spawning a client.
- [Two pairs](rejected.jsonl) were repeated in full because oha's descriptor count passed 500 before observation, reaching 504 at one worker and 501 at two. The accepted repeats occupy their original pair positions (2 and 9) in the raw files and ran in separate queue holds. The descriptor counts include all socket types. Two shell runs interrupted during harness edits were also excluded and repeated.
- At 500, median observed ramp time was 25.6 ms for the engine and 109.1 ms for oha at one worker, 22.0 and 105.8 ms at two. The difference is about 2.8% of a three-second run. Ramp includes process startup and the artificial pauses. The small two-worker throughput difference is within that scale. The engine's first-wave budget is independently enforced. External sampling cannot guarantee an instantaneous bound for oha.
- The client histogram uses fixed storage. Peak physical footprint measures each whole client process, including oha's result collection, during a three-second run. No extrapolation to longer durations is implied.

## Moving from the stock reactor

[First measurements](baseline.txt) used the public `http.ClientReactorCore` from the pinned `pkg/http/h1/outbound_reactor.blood` and its neighbours. The driver prepared requests, consumed open/read events, verified status and length, and returned each body handle. No changes were made to the reactor. With default idle limits at 50 slots the short probe recorded 3,590 dials for 7,220 completions. A longer default-pool attempt hit the driver's failure assertion. The precise error was not captured, so the short probe is diagnostic only. Raising both idle limits to concurrency kept exactly 50 or 500 dials. The first three-second runs completed 554,459 and 558,513 requests respectively.

The following experiments used one worker and 50 connections. Each change has its own five interleaved three-second pairs. Compare rows within each pair, since conditions differed between batches.

1. **Stock to v1** gave 99.1% more throughput and 50.0% less CPU per success. The hot allocation count fell from a median 15.34 per response to zero. This is a grouped change. It replaces the request preparation and body-handle cycle with a fixed wire image, reusable slots, a streaming decoder and persistent read interest. No individual gain is attributed to those parts.
2. **v1 to v2** gave 3.8% more throughput and 3.4% less CPU per success. The nonblocking socket uses read/write after Blood connects and configures it. The previous version used recv/send. Partial writes still resume at the accepted offset.
3. **v2 (rw) to v3** compared the parser alone with byte-for-byte reuse of a validated fixed-length head. Median throughput rose 0.8% and CPU per success fell 2.2%. The ranges overlapped and p99 rose from 323.6 to 362.5 µs. User CPU fell from 0.276 to 0.190 µs per success. This was a small and noisy throughput gain. The cache costs up to 512 bytes of payload per slot.

| Conns | Client | Workers | Runs | Req/s | CPU µs/req | Switches | Peak MB | p50 µs | p99 µs | Client cores | Server cores |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 50 | stock | 1 | 5 | 188208 [186852–190045] | 5.295 [5.244–5.334] | 1237 [765–1436] | 2.769 [2.753–2.769] | 257 [256–258] | 372.7 [366.6–385] | 1 [1–1] | 0.68 [0.65–0.69] |
| 50 | v1 | 1 | 5 | 374805 [372797–378700] | 2.65 [2.632–2.664] | 1640 [1287–2417] | 1.884 [1.884–1.884] | 120.3 [118.3–121.3] | 268.3 [259.1–280.6] | 0.99 [0.99–1] | 1.39 [1.32–1.51] |
| 50 | v1 | 1 | 5 | 372941 [366565–378657] | 2.667 [2.632–2.71] | 2018 [1266–2985] | 1.884 [1.884–1.884] | 120.3 [119.8–121.3] | 284.7 [262.1–294.9] | 0.99 [0.99–1] | 1.42 [1.39–1.53] |
| 50 | v2 | 1 | 5 | 387020 [378028–391581] | 2.575 [2.545–2.619] | 1623 [1186–3006] | 1.884 [1.884–1.884] | 114.7 [112.6–115.7] | 274.4 [262.1–299] | 1 [0.99–1] | 1.55 [1.44–1.57] |
| 50 | rw | 1 | 5 | 361659 [326303–374438] | 2.728 [2.644–2.942] | 6697 [4248–23651] | 1.884 [1.868–1.884] | 116.7 [115.7–119.8] | 323.6 [294.9–405.5] | 0.99 [0.96–0.99] | 1.6 [1.58–1.69] |
| 50 | v3 | 1 | 5 | 364690 [328581–385721] | 2.669 [2.558–2.932] | 14726 [7273–21180] | 1.917 [1.917–1.917] | 113.2 [110.1–118.3] | 362.5 [305.2–401.4] | 0.97 [0.96–0.99] | 1.54 [1.48–1.72] |

| Conns | Ratio | Workers | Req/s | CPU/req | Peak | V8 |
|---:|---|---|---:|---:|---:|---|
| 50 | v1/stock | 1/1 | 1.991 | 0.5 | 0.681 | – |
| 50 | v2/v1 | 1/1 | 1.038 | 0.966 | 1 | – |
| 50 | v3/rw | 1/1 | 1.008 | 0.978 | 1.017 | – |

## Limit and server headroom

[Blood line profiles and sample excerpts](profiles.txt) were taken separately from the timed pairs. At 50 connections the stock profile put 22.9% of samples in kqueue changes and 5.6% in ioctl. In v1, 45.1% were in sendto and 44.2% in recvfrom. The final profile put 48.7% in write, 44.7% in read and 2.2% in the kqueue wait. A separate two-second `/usr/bin/sample` showed 725 write, 633 read and 42 kevent64 leaf samples. At 500 it showed 646 write, 653 read and 62 kevent64 leaves. The final profile's 131 whole-process allocations include setup. The warmed counter measures the worker loop only.

The evidence points to the **client and the local TCP path** limiting the one-worker run. The client occupied nearly a full core, with a median 92.7% of its CPU time in the kernel across the two 50-connection batches with one engine worker. Each ordinary transaction needs a write and at least one read. Adding client workers increased total CPU and reduced median engine throughput. The results do not isolate a particular kernel lock or prove an absolute ceiling.

In [the sensitivity check](capacity.jsonl) the server ran with 2, 4, 6, 6, 4 and 2 workers, each time with a single engine worker. The four-worker fixture delivered up to 387,507 req/s at 50 and 372,104 at 500. A server sample at 500 showed 987 kevent64 leaves across four serving threads and uneven work distribution. Adding server workers did not consistently increase throughput. The large spread, including one six-worker trial at only 0.52 client cores, limits how precisely these data can separate scheduling and server effects. These twelve diagnostics are excluded from V8.

| Connections | 2 server workers, req/s | 4 server workers, req/s | 6 server workers, req/s |
|---:|---:|---:|---:|
| 50 | 258646, 382636 | 210395, 387507 | 199621, 103375 |
| 500 | 250634, 355733 | 176501, 372104 | 227560, 332446 |

## Verification

The launcher's negative test expects exit 2 before spawning oha. Release tests, workspace check and scoped lint passed. The last command, workspace lint, returned 1 for two warnings outside this spike.

```text
ok: built ramp.main -> /Volumes/SSD1TB/program-files/ME/_worktrees/bruno-blood/bruno-blood-s7/spikes/engine/.blood/guard/../ramp
ok: check
ok: 0 lint findings
Cannot bound oha startup batches above two workers at this concurrency
startup guard exit=2
ok listed=0 picked=15 executed=15 passed=15 failed=0 skipped=0 refused=0
ok: check
ok: 0 lint findings
bench/memory/footprint.blood:12:1: warning lint[unwired_export] (bench.memory.parse_footprint): `bench.memory.parse_footprint` is public and tested, but no production code reaches it: built and never wired in | fix: call it from the path it replaces, or delete it and its tests
bench/server/reactor.blood:18:18: warning lint[silent_catch] (bench.server.accept): catch-all arm drops the failure: it neither fails again, reports it, nor returns an error value | fix: name the failures this arm expects, and let the rest propagate or report them
```
