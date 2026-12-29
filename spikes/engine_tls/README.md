# S8 · Apple's TLS under the S7 engine

HTTPS with TLS 1.3 through Network.framework, public API only, macOS judging the certificate of every new connection. Apple M4 (10 cores), macOS 27.0, Blood 0.0.26 at `--opt 3`, `oha` 1.17.0, the repository's TLS server with four workers on 127.0.0.1:18444. [Raw rows](bench/results).

## Result

**V9 is not met against `oha` with one worker, its reference.** One process of ours reaches 57% of the req/s at 1.7–1.8 times the CPU. Two processes reach 97–101% of the req/s at 1.9–2.1 times the CPU. Two processes do meet V9 against `oha` with two workers; read the note on that below. Memory passes everywhere.

Medians of ten interleaved rounds of three seconds. `own`, `inline` and `ring` are our three designs, `x2` is two worker processes. Req/s (range) and p99 are the steady state, every connection having answered twice. CPU per request is the whole process with its workers, opening the connections included, and in brackets the steady state.

| Client | 50 conns: req/s | CPU µs | MB | p99 ms | 500 conns: req/s | CPU µs | MB | p99 ms |
|---|---|---|---|---|---|---|---|---|
| own | 142,500 (141,741–143,682) | 7.12 (7.01) | 9.1 | 0.40 | 134,561 (133,534–138,205) | 8.38 (7.43) | 48.2 | 4.70 |
| own x2 | 251,082 (241,892–257,672) | 7.97 (7.94) | 15.2 | 0.31 | 213,895 (208,433–225,641) | 9.82 (9.31) | 54.9 | 2.97 |
| own x3 | 220,964 (218,984–225,334) | 13.58 (13.51) | 19.8 | 0.48 | 217,537 (216,439–219,242) | 14.32 (13.71) | 59.9 | 3.33 |
| inline | 121,656 (120,773–122,780) | 8.33 (8.21) | 8.9 | 0.46 | 116,032 (114,282–118,004) | 9.71 (8.61) | 48.0 | 5.18 |
| inline x2 | 239,822 (235,500–248,064) | 8.35 (8.31) | 15.1 | 0.37 | 223,123 (216,469–228,369) | 9.47 (8.93) | 54.4 | 3.12 |
| ring | 78,802 (78,213–79,089) | 21.47 (21.28) | 9.1 | 0.69 | 75,502 (75,095–76,351) | 23.74 (22.04) | 46.2 | 7.62 |
| `oha`, 1 worker | 247,208 (241,900–251,149) | 4.20 | 217 | 0.28 | 213,646 (209,726–216,950) | 4.71 | 183 | 3.13 |
| `oha`, 2 workers | 246,355 (238,762–272,465) | 8.21 | 242 | 0.47 | 248,459 (242,846–259,416) | 7.87 | 220 | 2.99 |
| `oha`, 3 workers | 219,022 (216,767–223,915) | 13.68 | 212 | 0.47 | 218,417 (212,841–222,002) | 13.27 | 209 | 5.08 |
| `oha`, 10 workers | 213,316 (210,977–216,848) | 22.52 | 198 | 0.50 | excluded, see below | | | |
| Blood's `tls`, **not security-audited** | 373,148 (361,655–380,631) | 2.69 (2.67) | 5.0 | 0.28 | 355,840 (338,885–373,280) | 2.89 (2.80) | 22.7 | 2.13 |

V9 asks for at least 80% of the req/s, at most 1.5 times the CPU and at most 1.5 times the memory. Whole run, opening the connections included on both sides, as in S7:

| Ours | 50, `oha` 1 worker | 50, same workers | 500, `oha` 1 worker | 500, same workers |
|---|---|---|---|---|
| own | 57% 1.70x 0.04x **fail** | the same | 57% 1.78x 0.26x **fail** | the same |
| own x2 | 101% 1.90x 0.07x **fail** | 102% 0.97x 0.06x pass | 97% 2.09x 0.30x **fail** | 83% 1.25x 0.25x pass |
| inline x2 | 97% 1.99x 0.07x **fail** | 97% 1.02x 0.06x pass | 100% 2.01x 0.30x **fail** | 86% 1.20x 0.25x pass |
| own x3 | 89% 3.24x 0.09x **fail** | 101% 0.99x 0.09x pass | 99% 3.04x 0.33x **fail** | 97% 1.08x 0.29x pass |
| Blood's `tls`, not audited | 150% 0.64x 0.02x pass | the same | 153% 0.61x 0.12x pass | the same |

- Every verdict is the same in each of the ten rounds and on the steady state alone. The narrowest pass is own x2 at 500 with the same workers, 80–88% of the req/s. Against the best req/s and the best CPU of any `oha` setting the verdicts are those of the 1-worker columns.
- All 230 runs were valid. The server counted each of the 113,186,703 requests of our clients once (36,570,500 of them through Blood's `tls`): no error, no timeout, no lost connection, every certificate checked, no heap allocation of ours after warm-up.
- **Two busy clients pay for each other in the kernel.** `oha` goes from 4.2 to 8.2 µs with a second worker and gains nothing, Blood's `tls` (not audited) from 2.7 to 8.3 µs. So "same workers" compares us with a setting that costs `oha` twice its best. Against a server with two workers instead of four the pass still holds: own x2 271,583 req/s at 7.33 µs, `oha` 292,194 at 6.85 µs.
- `oha` with ten workers at 500 connections is excluded, as in S7: in five of ten runs it opened more than 100 sockets at once, up to 139. Its median was 211,532 req/s at 22.6 µs and would decide nothing.

## What each change won

| One process, 50 connections | req/s | CPU µs | System calls | Instructions | Switches | Copies of received bytes | `malloc` and `free`, all Apple's |
|---|---|---|---|---|---|---|---|
| ring: Apple's queue reports to the engine thread | 78,802 | 21.28 | 15.1 | 178,000 | 2.48 | 1 | 36.6 |
| Round 1, inline: our framer above TLS decodes and answers on Apple's queue | 121,656 | 8.21 | 8.0 | 86,600 | 0 | 0 | 14.0 |
| Round 2, own: sockets of ours below Apple's TLS | 142,500 | 7.01 | 4.0 | 79,800 | 0 | 1 | 18.0 |

Within 3% of its design, so no help: ring with 2 and 4 engine threads (77,151 and 76,419), 2 threads on one shared dispatch queue (78,206), receives of 4 KiB and 1 MiB (78,547 and 78,872), batched sends (80,983), a second lane for inline and own (120,265 and 140,597), ten privacy contexts (142,794).

## Why one process stops there

- Apple runs all connections of a process on one serial queue, `com.apple.network.connections`. The process stays at 0.99 cores in inline, own and the bare loop; ring's 1.67 include its engine thread. The [bare loop](floor.blood) with nothing of ours in it is no faster (114,000–118,000 req/s, 8.5–8.8 µs), on a plain queue, by quality of service, on a workloop or by service class. A connection group is refused for TLS over TCP. Only more processes get past one core; a second one costs 6 MB and 33–113 µs for merging the results.
- On one core V9's 80% means 5.06 µs per request at 50 connections. In a [sample](bench/results/where.txt) of own, 2.6% of the time is ours. The rest is `write` 17.7%, `read` 16.0%, reference counts 13.7%, cryptography 7.8%, `recvmsg` 7.3%, heap 7.3%, BoringSSL 6.3%, Network.framework 5.9%, copying 3.3%, other 12.2%. Without a line of ours it would still need 6.8 µs.
- 11.4% goes into the framework asking a socket it has no use for. Five public ways to stop that failed; without it the estimate is 6.0 µs, still short.

## Opening connections

Median ms until every connection has answered twice, three rounds; certificates take 0.42–0.47 ms each, one after another, and nothing per request.

| Arrangement | 50 | 100 | 200 | 500 |
|---|---|---|---|---|
| One privacy context; batches of 10, 25 or 50, or 10 lanes, change less than 5% from 100 up | 45 | 133 | 650 | 7,953 |
| One context, two host names | 40 | 99 | 289 | 2,451 |
| 2 / 5 / 10 lanes, a context each | 34 / 31 / 29 | 79 / 61 / 57 | 248 / 121 / 95 | 2,345 / 643 / 361 |
| **A context per 50 connections**, used everywhere here (per 25) | 45 (37) | 84 (69) | 140 (112) | 356 (265) |

Worse than quadratic: for each new connection the framework copies the path of every other one of its context, each with a list of all of them (`nw_association_update_paths`, 95% of the samples).

## Each request once

[`correct.sh`](bench/correct.sh), [`double-check.sh`](bench/double-check.sh) and [`dies.sh`](bench/dies.sh) compare the server's counter with ours for every design: 33 of 33 right, three times over ([rows](bench/results/correct.jsonl)).

- Slow answers, answers after the limit, stops in the middle, 50 MB answers, one request per connection: the server saw each request once, and none was sent again.
- Server killed with 50 requests out, ten times per design: 1,500 errors, no request unaccounted for. Unknown CA or a name the certificate does not cover: no request leaves.
- A server that answers twice in one write: no second request goes out there. Bytes that arrive after the next request left cannot be told from its answer by any HTTP/1.1 client.
- 1,000 connects and cancels a round, 16 rounds per design and 50 for own: descriptors constant, no connection left in the framework. Memory and threads are not flat from round 1, as the task asked, but they stop growing, which answers S1's open question: memory rises by up to 7% until round 8–12 and ends below or near its start (own 10,256 KiB after round 1, 10,912 at round 8, 9,136 after round 50), threads by up to 3, to at most 10 ([rows](bench/results/churn-long.jsonl)).

## Interface as used

| | ring | inline and own |
|---|---|---|
| Engine | S7's `pool.run` over its [`Transport`](loop/transport.blood), unchanged | [`direct.run(office, plan, stop, gate)`](direct/run.blood), same `Plan` and `Report`; the engine thread only dials, watches the clock and ends the run |
| Events | One [ring](apple/ring.blood) and one wake descriptor per engine thread; a system call only when the reader sleeps | None: Apple's queue decodes and answers in our framer |
| Next request | `write` fails if anything of the last answer is unread or came before the last send had left | Goes in a later turn of the queue, once all that TLS held was read |
| Memory | Used again after `cancelled`, the last event; ids carry a generation | The same |

An engine that wants the speed of inline or own must let a callback drive it, not only `poll`.

## Lessons: Blood 0.0.26 and the framework

| Symptom | Cause | Fix |
|---|---|---|
| A server that closes instead of answering is noticed only by the clock | With nothing left to read, a clean end is reported only to a receive posted above our framer | Act on that receive |
| A 50 MB answer stops at 41,615,283 bytes; an answer sent twice is credited to the next request | With no receive posted above, the framework takes one piece out of TLS per event | Keep one posted that only the end completes |
| Crash in `nw_framer_write_output_data` after a stop | A turn queued with `nw_framer_async` runs even when the framer is gone | A stop handler clears the pointer; the turn asks whether the connection is still held |
| A connection cut by `kill -9` looks like a clean end | The framework does not report a missing `close_notify` | Open: an answer that only ends with its connection may be cut short |
| A refused certificate hangs | It arrives as `waiting`, not `failed` | Treat `waiting` as final |
| A check passed on nothing | Its 10 ms limit struck while connecting: 0 sent, 0 seen | Every rule also demands that its event happened |
| `ObjcBlock` cannot enter a task | It is not shareable | Global blocks laid out by hand, owner at +32; memory used again, never freed |
| `cannot provide` in a helper; `no method` in a sibling file | Only `main` and `test` provide `PoolTasks` and `Libc`; a `priv` method ends at its file | Ask with `needs`; write a free `priv fn` |

## Not measured, not proven

- Loopback only, where the framework uses BSD sockets. A real network may take another path.
- own dials 127.0.0.1 only and needs two descriptors per connection; name lookup, address choice and proxies would be ours to write.
- Secure Transport on this engine: Apache, the only TLS 1.2 server here, is itself the limit. S1's 0.48–0.60 times `oha`'s CPU, at TLS 1.2 only, stays the only figure.
- Why the bare loop costs more than inline, and which kernel lock two clients wait for. More ports or addresses per group: the server has one port.
- Blood's `tls` was measured for speed alone, with macOS judging the certificate after it. Its package calls itself unaudited.

## Run it

```sh
export BLOOD_OFFLINE=1; S=spikes/engine_tls; held() { tools/queue.sh alone $S/bench/serve.sh "$@"; }   # 75 = busy
$S/bench/build.sh all; tools/blood.sh test spike_engine_tls; tools/blood.sh check; tools/blood.sh lint $S
held $S/bench/correct.sh; held $S/bench/dies.sh own; SERVER_ROOT=$S/.blood/double held $S/bench/double-check.sh
CONNS=50 ROUND=1 held $S/bench/pairs.sh $S/bench/variants $S/.blood/pairs.jsonl; $S/bench/table.sh $S/.blood/pairs.jsonl
CONNS="50 100 200" held $S/bench/setup.sh; held $S/bench/where.sh own   # 500 takes minutes: pick rows with ONLY
tools/queue.sh compile $S/bench/serve.sh $S/bench/churn.sh own 50         # not timed, so it shares the machine
```
