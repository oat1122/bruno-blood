# K2-a measurements, 2026-12-29

Apple M4, 10 cores, 16 GB per docs/plan.md §6 and the task brief. macOS 27.0 build 26A428 from sw_vers. Blood 0.0.26 release (--opt 3). oha 1.17.0. The sandbox denied a direct CPU model query.

## Reproduce

From the worktree root, run each command separately. The scripts acquire tools/queue.sh for measurements and use tools/blood.sh for builds. See [server and datasets](../server/README.md) and [resource and TLS runs](../oha/README.md).

```sh
bench/server/reference.sh
bench/oha/run.sh http capacity
bench/oha/run.sh http capacity repeat
bench/oha/run.sh http capacity pairs
bench/oha/run.sh http capacity confirm
jq -s -f bench/oha/compare.jq bench/results/http-capacity.json bench/results/http-capacity-repeat.json
jq -s -f bench/oha/compare.jq bench/results/http-capacity-repeat.json bench/results/http-capacity-confirm.json
```

Each five-round batch starts `bench/server/.blood/server 4`. Warm-up and sample commands below use the absolute client in the task. In the sample command, THREADS is 10, 1 or 2 and C is 50 or 500. Pair measurements launch two clients with THREADS=1 and C=25 or 250 apiece. The working set is HTTP/1.1 keep-alive with a fixed 11-byte JSON response. The response counts and bytes in oha's JSON must agree.

```sh
oha=/Volumes/SSD1TB/caches/bench-rivals/dl-oha/oha
"$oha" --http-version 1.1 --no-tui --disable-compression -w -t 5s -c 500 -z 1s --output-format quiet http://127.0.0.1:18080/fast
"$oha" --no-tui --output-format json --http-version 1.1 --disable-compression -w -t 5s -z 3s -c "$C" --worker-threads "$THREADS" http://127.0.0.1:18080/fast
```

## HTTP medians

Each sweep contains ten accepted 3 s trials per cell. A, B and C are the initial, repeat and confirm runs, in req/s. The last two columns are medians of C's per-run percentiles. The corresponding JSON summaries include every range. The 10% repeatability requirement remains open.

| Workers | Connections | A | B | C | B to C | p50 ms | p99 ms |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 50 | 164290 | 240750 | 254461 | +5.7% | 0.196 | 0.477 |
| 1 | 500 | 170711 | 202089 | 216759 | +7.3% | 2.044 | 5.452 |
| 2 | 50 | 193461 | 224761 | 238915 | +6.3% | 0.186 | 0.497 |
| 2 | 500 | 188404 | 220414 | 247674 | +12.4% | 2.076 | 4.279 |
| 10 | 50 | 197637 | 206293 | 213885 | +3.7% | 0.217 | 0.685 |
| 10 | 500 | 190394 | 218786 | 217723 | −0.5% | 1.952 | 7.887 |

Five of six rates changed by more than 10% from A to B (up to 46.5%). From B to C, one rate and three p99s changed by more than 10%. There is no verified cause for the drift. For S7, use one client worker at 500 connections for a provisional matched-worker comparison. Two one-worker processes delivered 11.7% more than C's single worker there. Use 50 connections for diagnostics until CPU sampling establishes headroom. No configuration is certified for V8 or V9.

## Blood comparison

```text
http.Conn ns/request min=101 median=102 max=129 allocs=0
bench.server ns/request min=85 median=87 max=109 allocs=0
```

The fixed workload's dispatch cost fell by 15 ns (14.7%). This is an in-memory comparison. It does not by itself establish network headroom. The release test for the live loop also checks the heap counter across poll, read, dispatch and write after the first request.

## Trial history

The pilot used the same command with one accept per listener wake. It stopped on sample 59 with 18 connection errors. pilot.jsonl and pilot-rejected.jsonl keep those results. After changing to at most 32 accepts per wake, an attempt stopped on sample 19 with 35 resets. A rejected and replaced a 500-connection trial with 42 resets. C rejected and replaced a 500-connection trial with 20 errors. The rejection log is cumulative. Each accepted measurement has only HTTP 200 responses and the expected payload total. No rejected sample contributes to the medians.

The two-client check used two adjacent starts with one worker per process. The median combined rate at 50 connections was 232,400 req/s (202,360–261,124). At 500 it was 242,105 req/s (209,154–270,340). Relative to the second sweep's single one-worker process this is −3.5% and +19.8%. The server sustained higher rates at 500. At 50 this test did not demonstrate headroom over one worker. Variation between sweeps prevents identifying the limiting component from throughput alone.

## Limits of the sandbox

Resource measurements and HTTPS require the coordinator's run. No CPU time or peak footprint is inferred from latency. No TLS performance or protocol negotiation has been verified. The local CA and certificate generation succeeded. The following commands were blocked.

```text
/usr/bin/time -l true
time: sysctl kern.clockrate: Operation not permitted
/usr/sbin/sysctl -n machdep.cpu.brand_string
sysctl: sysctl fmt -1 1024 1: Operation not permitted
ps -o pid,etime,command -ax
zsh:1: operation not permitted: ps
tools/queue.sh bench/server/https.sh 1.3
httpd: Could not open configuration file /Volumes/SSD1TB/program-files/ME/_worktrees/bruno-blood/bruno-blood-k2-server/bench/server/httpd.conf: Operation not permitted
```

## Blood lessons

- The server Handler API needs a complete reply in tx on return. Blocking there would stall all sockets on that worker. A FIFO of equal-delay deadlines and Poll.wait timeouts keeps delayed keep-alive responses off the worker pool.
- Creating thousands of files with std.sys.write_text incurred an atomic replacement per file. std/sys/fs.blood routes Fs.write through write_atomic. The generator owns an empty destination, so opening with .CreateNew, writing directly and closing avoids that work and fails on a collision.
- A burst of 500 connects sometimes produced resets. The cause is unconfirmed. Accepting up to 32 per wake did not eliminate them. Retain rejected measurements separately and require complete, error-free client output for every accepted sample.
