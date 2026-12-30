# HTTP/1.1 worker API

## Single exchange

Use `net.h1` and a long-lived `net.r#loop.Resolver`. Run the resolver on a separate worker. Each client has its own poller and keeps one connection, either active or idle. Close it under the same transport layer. The [loopback fixture](fixture_tests.blood) shows the provider, fork and teardown order.

```blood
Client.open(resolver: view net.r#loop.Resolver, stop: view std.sync.Atomic<bool>) -> Client
    needs { std.sys.Poll } fails { std.sys.IoError }
Client.send<S: Stream>(mut c: Client, r: Request, mut stream: S) -> Outcome
    needs { net.r#loop.Transport }
Client.close(move c: Client)
    needs { net.r#loop.Transport, std.sys.Net, std.sys.Poll } fails { std.sys.IoError }
Client.waker(mut c: Client) -> std.sys.Waker fails { std.sys.IoError }

Stream.event(mut s: Self, event: Event) -> bool
Stream.upload(mut s: Self, mut chunk: std.bytes.Bytes) -> bool
```

- [Request](request.blood) takes a [pool.Key](../pool/key.blood), method, target, ordered headers, body and two nanosecond budgets. The whole budget includes DNS and any retry. After DNS, all attempts share one connect deadline. The client alternates address families starting with the first result, launches the next attempt after 250 ms or on failure, and keeps earlier attempts open. The first successful connection wins. Cancellation and timeout close all pending attempts. Set the shared stop flag with release ordering to cancel. A client that gave a `waker` sleeps until something happens or a time limit ends, so wake it after setting the flag; `wake` works from any thread. One that gave none looks at the flag every 10 ms. Release the waker once nobody can cancel any more.
- Key fields are host, port, scheme, TLS settings, client certificate and proxy. Supply stable, distinct identities for different configurations. TCP rejects HTTPS and tunnels. `Request.via` names the proxy: without `tunnel` the key is the one of the proxy, which gets the whole address as target; with it `mac.tls.Tls` opens the tunnel.
- Outbound header values follow a generated colon and space. Host and framing are filled in when omitted. `Body.Memory` borrows bytes. `Body.Chunks` calls upload on demand until an empty piece. Supply a length for fixed framing or omit it for chunked transfer. A false upload result aborts the send.
- A server that ignores Expect gets one second to respond before upload starts. Uploads continue while a 2xx response streams in. After a write failure the client checks for buffered response bytes.
- [Events](events.blood) arrive as Status, Header, Headers, Body and Trailer. Headers marks the blank line for each status including informational replies. Response values include the whitespace after the colon. Each folded line break and its indentation become one space. Event bytes are borrowed until the callback returns. Consume or copy them there. Return false to cancel. The parser bounds metadata at 64 KiB and streams body bytes without accumulating them. It accepts up to 16 interim replies and rejects protocol upgrades.
- [Outcome](client.blood) includes status, payload length, accepted wire bytes, reuse, the number of attempts, timings and an optional fault. `renewed`: it went out again because the connection that was kept had closed. Final statuses from 200 through 999 are responses. Surplus bytes after a complete response retire the connection. Load mode still rejects surplus in the decoder. The only automatic retry is one stale idle close or reset before any response byte for an idempotent method with replayable input. A timeout never retries.

## The parts of a send

A send over HTTP/2 makes its connection with the same client, and may end up over HTTP/1.1. These are the steps of `Client.send` for it.

```blood
Client.begin(mut c: Client, timeout_ns: u64)                           needs { net.r#loop.Transport }
Client.go_on<S: Stream>(mut c: Client, r: Request, mut stream: S) -> Outcome    needs { net.r#loop.Transport }
Client.holds(mut c: Client, key: net.pool.Key) -> bool                 needs { net.r#loop.Transport }
Client.dial(mut c: Client, r: Request)                                 needs { net.r#loop.Transport } fails { Fault }
Client.speaks_h2(mut c: Client) -> bool                                needs { net.r#loop.Transport }
Client.talk<S: Stream>(mut c: Client, r: Request, mut stream: S)       needs { net.r#loop.Transport } fails { Fault }
Client.part_with(mut c: Client) -> Option<net.r#loop.Parcel>           needs { net.r#loop.Transport, std.sys.Poll }
Client.discard(mut c: Client, parcel: net.r#loop.Parcel)               needs { net.r#loop.Transport, std.sys.Poll, std.sys.Net }
Client.awake(c: Client) fails { Fault }
Client.rest(mut c: Client, until: u64)                                 needs { net.r#loop.Transport } fails { Fault }
approve(r: Request) fails { Fault }

may_repeat(loss: Loss, tries: u64, heard: bool) -> bool
Client.again(mut c: Client, r: Request, loss: Loss) -> bool
Client.set_out(mut c: Client, reused: bool)
Client.record(mut c: Client, change: (mut Outcome) -> ())
Client.hear(mut c: Client)
Client.conclude(mut c: Client, why: Option<Fault>) -> Outcome
```

`begin` starts the clock and the count of attempts, and closes a connection that was switched to another protocol. `send` is `begin` and `go_on`. After `dial` the connection is either used here with `talk`, or given away with `part_with` to another worker. `awake` and `rest` fail when the send was cancelled or its time is over. `approve` is the check that `send` makes before it connects.

[`may_repeat`](again.blood) is the one rule for sending a request once more, over HTTP/1.1, over HTTP/2 and in a load run over HTTP/2. `again` asks it for the send of this client. When a kept connection closed without a word, that is allowed only once in a send, only for a method that does no harm twice, and only with a body in memory. Whoever carries the request elsewhere tells the client what happens: `set_out` for every attempt, `hear` when something of an answer comes, `record` for the rest of the outcome, and `conclude` at the end.

## Transport and DNS

The [transport contract](../loop/transport.blood) uses generation-tagged tokens. Capture `io.target` at start and track attempts by token. One client can have up to 96 pending dials. The first writable signal completes a dial. The TLS layer reports its handshake duration through connected. Tcp answers None for a loopback socket that got the very port it dials, because that socket is connected to itself. Poll must re-signal unread input, including buffered plaintext and EOF, and deliver pending events on zero-duration waits. Use the poller's shared `std.sys.WAKE_TOKEN` and drain coalesced completions. Retire stale callbacks on close.

```blood
net.r#loop.Connections.open(target: std.sys.SocketAddr, capacity: u64) -> Connections
    needs { std.sys.Poll } fails { std.sys.IoError }
Connections.capacity(io: Connections) -> u64
Connections.shutdown(mut io: Connections) needs { std.sys.Poll, std.sys.Net } fails { std.sys.IoError }
index(id: std.sys.Token) -> u64

Transport.start(mut io: Connections, id: std.sys.Token) -> bool
Transport.connected(mut io: Connections, id: std.sys.Token) -> Option<u64>
Transport.poll(mut io: Connections, mut events: Vec<std.sys.PollEvent>, wait_ns: u64) fails { std.sys.IoError }
Transport.write(mut io: Connections, id: std.sys.Token, src: [u8]) -> Flow
Transport.read(mut io: Connections, id: std.sys.Token, mut dst: std.bytes.Bytes) -> Flow
Transport.speaks_h2(mut io: Connections, id: std.sys.Token) -> bool
Transport.flushed(mut io: Connections, id: std.sys.Token) -> bool
Transport.detach(mut io: Connections, id: std.sys.Token) -> Option<Parcel>
Transport.attach(mut io: Connections, id: std.sys.Token, parcel: Parcel) -> bool
Transport.close(mut io: Connections, id: std.sys.Token)

give(mut io: Connections, id: std.sys.Token) -> Option<Parcel> needs { Transport, std.sys.Poll }
take(mut io: Connections, id: std.sys.Token, parcel: Parcel) -> bool needs { Transport, std.sys.Poll, std.sys.Net }

Resolver.new() -> Resolver
Resolver.serve(r: Resolver) needs { std.sys.Dns }
Resolver.submit(r: Resolver, host: str, mut queue: std.sys.Poller) -> std.sync.Channel<Vec<str>> fails { std.sys.IoError }
Resolver.stop(r: Resolver)
Resolver.release(move r: Resolver)
```

The four methods in front of `close` have defaults, so a layer that knows nothing of HTTP/2 needs no change. `give` and `take` move an open connection from one worker to another: a [Parcel](../loop/parcel.blood) is the connection on its way, and whoever holds it has to `take` it, if only to close it. Input that arrives meanwhile is reported by the next poll.

`Flow.Bytes(n)` advances by exactly n bytes. `Stopped(n)` accepts that prefix and terminates the write. Wait, Failed, Eof and Reset accept zero bytes. Use `Flow.Reset` for a reset or broken connection, `Eof` for orderly shutdown and `Failed` for other errors. Only orderly EOF completes a close-delimited body. Keep no borrowed slices across calls. Answer channels belong to the submitter. Stop the resolver before joining and release it afterward. A late system lookup can finish on the worker after cancellation.

## Load worker

In `net.pool`, pass a prepared Request containing the complete wire bytes, method class, expected final status and decoded length. Set close for an outgoing Connection close. Plan.until is absolute on the `std.perf.now_ns()` clock. Per-connection successes and total errors have optional caps, with zero meaning unlimited. `Plan.first` is a connection that is open already. Split the 96 outstanding dial budget across workers. Use Tcp for ordinary sockets, adding Direct on top for a macOS load worker with Libc authority. See the [benchmark](../pool/benchmark.md).

```blood
run(mut io: net.r#loop.Connections, plan: Plan, stop: std.sync.Atomic<bool>) -> Report
    needs { net.r#loop.Transport } fails { std.sys.IoError }
Report.new() -> Report
Report.merge(mut r: Report, other: Report)
Histogram.new() -> Histogram
Histogram.record(mut h: Histogram, ns: u64)
Histogram.merge(mut h: Histogram, other: Histogram)
Histogram.percentile(h: Histogram, percent: u64) -> u64

net.h1.Decoder.new(method: Method) -> Decoder
Decoder.reset(mut d: Decoder)
Decoder.feed(mut d: Decoder, src: [u8]) -> Progress
Decoder.finish(mut d: Decoder) -> Progress
```
