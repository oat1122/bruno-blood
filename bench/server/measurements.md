# K2-c localhost measurements, 2026-12-29

Blood 0.0.26, `--opt 3`, four server workers, oha 1.17.0. All loads used `tools/queue.sh`. The HTTP control binary was built from `bfcea32` in this worktree before editing.

## TLS 1.3 throughput and CPU

Medians of three 3-second samples per cell, changing only the oha worker and connection counts. Rates and CPU columns are medians of the individual metrics.

| oha workers | Connections | 200/s | Server cores | Client cores | Server CPU µs/200 |
|---:|---:|---:|---:|---:|---:|
| 1 | 50 | 234,035 | 1.188 | 1.041 | 5.076 |
| 2 | 50 | 241,090 | 2.920 | 2.016 | 12.119 |
| 10 | 50 | 213,047 | 2.710 | 4.652 | 12.668 |
| 1 | 500 | 213,562 | 0.834 | 1.043 | 3.903 |
| 2 | 500 | 263,643 | 2.209 | 2.026 | 8.379 |
| 10 | 500 | 219,022 | 2.949 | 4.799 | 13.468 |

With one oha worker, client CPU reached a full core at both connection counts. A second client worker gained 23.5% at 500 connections, demonstrating server headroom. At 50 the gain was only 3.0%. The 10-worker client ran slower than two workers in both cases. Changing the client alone raised throughput by 13.2% at 50 and 20.4% at 500 relative to that default. Aggregate CPU cannot rule out a saturated individual server worker.

The [Apache TLS 1.2 samples](../results/disturbed/tls1.2-apache-limited.jsonl) have one 10-worker trial per connection count. At 50 Apache delivered 49,710/s with 6.597 server cores (132.70 µs/200). At 500 it delivered 50,493/s with 6.868 (136.03 µs/200). The corresponding Blood server costs are about a tenth as high. This compares two implementations and protocols with different CPU accounting. The Apache data was filed under `disturbed`.

In an early one-second cold-start run I saw 26 connection resets with a 32-accept limit. The cause of the resets is unconfirmed. With a limit of 512 for TLS, 20 consecutive bursts of 500 requests with keep-alive disabled each produced 500 successes and no errors. The CPU samples use the same limit. HTTP retains the original limit of 32.

## Independent client processes

I ran `bench/oha/run.sh tls1.3 capacity pairs` in a temporary copy under `bench/oha/.blood` to keep generated results within the assigned folders. Each of the two processes had one oha worker. Ten pairs per connection count finished with no rejected samples. Their aggregate medians exceeded the single-worker client by 16.7% at 50 and 23.1% at 500 total connections. The same four-worker server handled more load at each count. The single-client runs were client-limited at both counts. The maximum server capacity remains unmeasured.

```json
[
  {
    "threads": 1,
    "connections_each": 25,
    "rps": {
      "min": 243814.09738384958,
      "median": 273149.01939641713,
      "max": 285303.49341225653
    }
  },
  {
    "threads": 1,
    "connections_each": 250,
    "rps": {
      "min": 239307.87683733244,
      "median": 262882.93382678425,
      "max": 276373.75515665987
    }
  }
]
```

## Plain HTTP on port 18080

Ten pairs of three-second trials with one oha worker, reversing binary order on alternate pairs. For each launch I ran the in-memory cost test, then warmed the listening server for one second at 500 connections before measuring 50 and 500. All responses were successful. The revised parser trims values only for headers the fixture uses.

The median rose 0.26% at 50 connections and fell 0.84% at 500. At 500 the new binary was faster in five pairs and slower in five. The difference is small relative to the spread, but this does not establish zero slowdown. In-memory dispatch improved from 78 to 74 ns with zero allocations. The c=500 range was 253,799–263,475/s before and 226,850–263,753/s after.

```text
http 50 baseline=275169 current=275893 change=+0.26%
http 500 baseline=259712 current=257533 change=-0.84%
http ns baseline=78 current=74 change=-5.13%
tls13 threads=1 c=50 trials=3 rps=234035 server_cores=1.188 client_cores=1.041 server_us=5.076
tls13 threads=1 c=500 trials=3 rps=213562 server_cores=0.834 client_cores=1.043 server_us=3.903
tls13 threads=2 c=50 trials=3 rps=241090 server_cores=2.920 client_cores=2.016 server_us=12.119
tls13 threads=2 c=500 trials=3 rps=263643 server_cores=2.209 client_cores=2.026 server_us=8.379
tls13 threads=10 c=50 trials=3 rps=213047 server_cores=2.710 client_cores=4.652 server_us=12.668
tls13 threads=10 c=500 trials=3 rps=219022 server_cores=2.949 client_cores=4.799 server_us=13.468
```

## How to interpret these samples

Each timed process used fresh connections and the following arguments. N is the oha worker count and C is the connection count. HTTP omitted `--cacert` and used port 18080.

```sh
oha=/Volumes/SSD1TB/caches/bench-rivals/dl-oha/oha
"$oha" --cacert "$ca" --http-version 1.1 -w -t 5s --no-tui --disable-compression \
    -c "$C" -z 3s --worker-threads "$N" --output-format json https://127.0.0.1:18444/fast
```

For TLS I started a fresh server for each sample, waited for its startup line and another 120 ms, ran one client and terminated the server. I sampled `getrusage(RUSAGE_CHILDREN)` before the client, after reaping it, and after reaping the server. Each difference in user plus system seconds belongs to the one child reaped in that interval. Server CPU includes startup, handshake and teardown. Cores are CPU seconds divided by the client's elapsed time. Server µs per response are server CPU seconds × 1,000,000 divided by HTTP 200 count. Each run required zero errors and exactly 11 bytes per success.

The coordinator's `bench/oha/run.sh tls1.3 full` sweep uses a warmed server, samples its CPU via ps and measures client resources with /usr/bin/time -l. Those measurements remain separate.

## Blood lessons

| Symptom | Cause | Fix |
|---|---|---|
| No `guide tls` topic or `TlsHandshake.server` | 0.0.26 uses different types for each role | Use the pinned package README and `handshake/server.blood`. Start with `TlsServer.handshake` and drive `ServerHandshake.step`. |
| `linear_not_consumed` on assignment after `Option.take` | Even an empty option of a linear value must be consumed | Use `std.mem.replace`, consume the displaced handshake, and drain all sessions on worker shutdown. |
| `worker_violation` capturing a connection initializer | The closure cannot cross the worker boundary | Capture the shareable listener configuration and create the initializer inside each worker. |
| Second pipelined delay got no wakeup | A fired timer was treated like a persistent poll registration | Schedule another deadline on Timer → Timer. The regression test failed with `0 != 1` before the fix. |
| Partial ClientHello test sometimes read zero bytes | A nonblocking read can race delivery | Wait for Poll readability before each advance, including EOF. |

## Verification output

The release tests cover one-byte reads, both close directions, EOF during the handshake, slot reuse and warm heap counters. The handshake times cover the two server steps only. The curl timestamps include TCP setup. The shared route checks cover keep-alive, delay, auth, CRUD, counter and control routes. The three clients compare every byte of all three large bodies with plain HTTP.

The following output combines the release tests, workspace check, scoped server lint, TLS test/check/lint, builds and the two smoke checks listed in [the fixture README](README.md).

```text
ok listed=0 picked=8 executed=8 passed=8 failed=0 skipped=0 refused=0
ok: check
ok: 0 lint findings
-----
-----
Certificate request self-signature ok
subject=CN=localhost
query-v2 test scope=reaching release=true
bench.server.warm TLS poll and response have zero allocations and HTTP close sends close_notify (depth 0, Direct) release
  pass cases=1
server handshake flight_ns=84333 finish_ns=3083

ok listed=0 picked=3 executed=3 passed=3 failed=0 skipped=0 refused=0
ok: check
ok: 0 lint findings
ok: built bench.server.main -> bench/server/.blood/server
ok: built bench.server.main -> /Volumes/SSD1TB/program-files/ME/_worktrees/bruno-blood/bruno-blood-k2-tls13/bench/server/.blood/tls13
http://127.0.0.1:18080 workers=4 delay_ns=20000000
ok: HTTP/1.1 keep-alive, 3 x 50000000 bytes, auth, CRUD, counter, stats/reset, 1000 delayed requests at c=500
http://127.0.0.1:18080 workers=1 delay_ns=20000000
-----
-----
Certificate request self-signature ok
subject=CN=localhost
https://127.0.0.1:18444 workers=4 delay_ns=20000000
ALPN protocol: http/1.1
Verification: OK
tcp=0.000155s through_tls=0.000772s
ok: HTTP/1.1 keep-alive, 3 x 50000000 bytes, auth, CRUD, counter, stats/reset, 1000 delayed requests at c=500
ok: /fast matches HTTP with curl, openssl and oha
ok: /slow matches HTTP with curl, openssl and oha
ok: /big matches HTTP with curl, openssl and oha
ok: /big-line matches HTTP with curl, openssl and oha
ok: /big-deep matches HTTP with curl, openssl and oha
ok: shared counter across openssl, oha and curl
{"ok":500,"seconds":0.051529667,"errors":{}}
{"ok":655598,"seconds":3.005479334,"errors":{}}
ok: temporary credentials removed
```

Workspace-wide `tools/blood.sh lint` exited 1. The finding is outside the server and runner directories.

```text
bench/memory/footprint.blood:12:1: warning lint[unwired_export] (bench.memory.parse_footprint): `bench.memory.parse_footprint` is public and tested, but no production code reaches it: built and never wired in | fix: call it from the path it replaces, or delete it and its tests
```

## TLS CPU samples

```text
workers=4 threads=10 c=50 ok=642377 errors={} rps=213928 server_cores=2.710 client_cores=4.606 server_us=12.668 client_us=21.533
workers=4 threads=10 c=500 ok=658239 errors={} rps=219022 server_cores=2.858 client_cores=4.799 server_us=13.050 client_us=21.912
workers=4 threads=1 c=500 ok=633018 errors={} rps=210503 server_cores=0.873 client_cores=1.041 server_us=4.148 client_us=4.946
workers=4 threads=1 c=50 ok=703011 errors={} rps=234035 server_cores=1.188 client_cores=1.041 server_us=5.076 client_us=4.446
workers=4 threads=2 c=50 ok=723864 errors={} rps=241090 server_cores=2.922 client_cores=2.024 server_us=12.119 client_us=8.393
workers=4 threads=2 c=500 ok=782641 errors={} rps=260281 server_cores=2.160 client_cores=2.010 server_us=8.299 client_us=7.724
workers=4 threads=2 c=500 ok=792386 errors={} rps=263643 server_cores=2.209 client_cores=2.026 server_us=8.379 client_us=7.686
workers=4 threads=2 c=50 ok=727742 errors={} rps=242281 server_cores=2.821 client_cores=2.015 server_us=11.641 client_us=8.318
workers=4 threads=1 c=50 ok=701222 errors={} rps=233449 server_cores=1.202 client_cores=1.040 server_us=5.149 client_us=4.455
workers=4 threads=1 c=500 ok=642224 errors={} rps=213562 server_cores=0.834 client_cores=1.043 server_us=3.903 client_us=4.882
workers=4 threads=10 c=500 ok=658279 errors={} rps=218967 server_cores=2.949 client_cores=4.748 server_us=13.468 client_us=21.681
workers=4 threads=10 c=50 ok=639395 errors={} rps=213047 server_cores=2.763 client_cores=4.703 server_us=12.968 client_us=22.077
workers=4 threads=10 c=50 ok=636473 errors={} rps=211998 server_cores=2.625 client_cores=4.652 server_us=12.383 client_us=21.942
workers=4 threads=10 c=500 ok=659007 errors={} rps=219148 server_cores=3.006 client_cores=4.871 server_us=13.715 client_us=22.228
workers=4 threads=1 c=500 ok=644568 errors={} rps=214330 server_cores=0.831 client_cores=1.043 server_us=3.876 client_us=4.866
workers=4 threads=1 c=50 ok=716225 errors={} rps=238596 server_cores=1.162 client_cores=1.043 server_us=4.872 client_us=4.371
workers=4 threads=2 c=50 ok=712822 errors={} rps=237395 server_cores=2.920 client_cores=2.016 server_us=12.299 client_us=8.494
workers=4 threads=2 c=500 ok=803843 errors={} rps=267394 server_cores=2.282 client_cores=2.031 server_us=8.535 client_us=7.594
```
