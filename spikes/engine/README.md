# S7 · HTTP/1.1 on macOS

The [measurements](bench/results/README.md) cover the stock Blood reactor, the changes to the client and the comparison with oha. [Benchmark instructions](bench/README.md) include the process counters and ramp-up policy.

## Using the worker

`spike_engine.pool.run(mut io, plan, stop)` runs one synchronous event loop. Create one `spike_engine.r#loop.Connections.open(target, capacity)?` per worker and defer `io.shutdown()?`. Provide the `Tcp` layer over `std.sys.Net`, `std.sys.Poll` and `std.os.Libc`. The [executable](main.blood) shows both the single-worker call and sharding with `for_n_bounded`. It accepts 1–500 connections and 1–4 workers. Its only target is GET /fast on 127.0.0.1 port 18080 for three seconds.

| Input | Contract |
|---|---|
| `Request` | Borrowed pre-encoded wire bytes, response method `.Head` or `.Other`, expected status and decoded body length. Keep the bytes alive for the entire run. |
| `Plan` | Connections for this worker, batch limit, absolute `until` on the `std.perf.now_ns()` clock, per-request timeout in ns and optional request cap per slot. Zero cap runs until the deadline. |
| `stop` | Shared `std.sync.Atomic<bool>`. Store true with release ordering to abort. Natural completion drains outstanding requests. Explicit cancellation closes them. |
| `Report` | Success, error, timeout (subset of errors), cancellation and dial counts, warm response and allocation counts, and mergeable latency histogram. Poll errors propagate. |

One slot has at most one outstanding request. Its token carries the slot in the low 16 bits and a generation above it. A failed dial, read, write, parse, validation or deadline retires the slot. There is no automatic retry. A completed response requiring close permits a **new** request on a new socket. A lost keep-alive racing a write can therefore cost one request. No outstanding request is replayed. The benchmark stops on any recorded error.

Each worker owns the kqueue, connection table, reusable 16 KiB read buffer, decoder per slot and counters. A dial occupies a batch position through its first full reply. The executable budgets at most 96 such dials across all workers. Successful steady-state writes retain the read registration. A short write switches to writable interest and keeps the unsent suffix. The loop checks cancellation around each poll, waits at most 10 ms, and scans deadlines at that cadence or faster for shorter timeouts.

## Response and latency

`h1.Decoder.new(method)`, `reset()`, `feed(bytes)` and `finish()` implement a streaming decoder. Only a complete response with the expected status and decoded length reaches the success counter. EOF completes a close-delimited body. Content-Length and chunked bodies must finish their own framing. Body bytes are counted and discarded. A cached complete fixed-length response head can be reused only after comparing all its bytes and checking the exact remaining length. Partial reads use the ordinary parser.

This spike handles HTTP/1.1, including HEAD, 204, 304, informational responses preceding a final reply, chunk extensions and trailers. It rejects upgrades, conflicting or repeated lengths, transfer codings other than chunked, extra bytes in the same read, malformed framing, lines over 8 KiB including CR, more than 32 KiB of header/trailer data excluding LF and more than 16 interim replies. No pipelining, tunnels, decompression, redirects, DNS, TLS, body storage or scripting.

Latency starts at dial for a new connection or immediately before the next send on reuse. It ends after parsing the complete reply. The histogram uses 7,424 fixed 64-bit counters per worker. Nearest-rank percentiles return the bucket's lower edge, exact through 255 ns with less than 0.8% relative quantization error thereafter. Workers merge histograms only after the run.

## Transport for S8

Implement the [Transport service](loop/transport.blood) as a Blood layer. Give the layer its own callback state. The engine only needs the following operations.

| Operation | Expected behavior |
|---|---|
| `start(mut io, id)` | Initiate a nonblocking connection. Report writable when the transport can take bytes. False means the layer has already cleaned up. |
| `poll(mut io, mut events, wait_ns)` | Replace the event list, respecting the wait limit. Return full tokens. Re-signal unread bytes and EOF until consumed. |
| `read(mut io, id, mut dst)` | Fill caller storage and return `.Bytes(n)`, `.Wait`, `.Eof` or `.Failed`. |
| `write(mut io, id, src)` | Return exactly the bytes accepted, including bytes accepted asynchronously. After `.Wait` or a short write, signal writable again when ready. Never retain a borrowed slice past the call. |
| `close(mut io, id)` | Retire the handle and invalidate further callbacks for this generation. |

Register `io.queue.waker(std.sys.WAKE_TOKEN)?` before launching callbacks. Share the waker with the producer, enqueue a completion with the original token, then call `wake()`. On the consumer side, translate the wake into ordinary readiness events in the layer's poll method. Drain queued completions because wakes can coalesce. Release waker handles after the producer stops. [The callback test](pool/callback_tests.blood) runs the worker via a synthetic transport and a real cross-thread kqueue wake. The TCP adapter uses the same poller directly.

## Blood 0.0.26 lessons

| Symptom | Cause | Fix |
|---|---|---|
| Thousands of dials at concurrency 50 in the stock probe | Default limits retain only eight idle connections per host and 64 total. The event driver returns many completed connections together. | Size both limits for concurrency before using the stock reactor as the keep-alive baseline. |
| High `kevent64` and `ioctl` cost even on reused sockets | Stock profiles showed repeated changes to the poll set and checks on the idle path. | Keep a slot and readable registration until a short write, close or error. |
| A task blocked in poll may wait while a single fork is queued | The pinned runtime's pool wakes a parked worker when a second job is queued. | The loopback and callback tests use a companion no-op fork, as in `std/sys/poll_tests.blood`. |
| Process profiles report allocations even with zero warm allocations | Startup builds the tables and buffers. `std.perf.heap_allocs()` counts the calling thread. | Take the delta on each worker after its first waves and merge after completion. |

The package is covered by the workspace's existing `spikes/*` member pattern. No additional package dependencies are needed.
