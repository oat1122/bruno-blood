# gRPC calls on the wire

`net.grpc.call` carries calls over one connection of [net.h2](../../h2/README.md). It knows neither schema nor window. `grpc.Channel` of Blood is not used, and its `grpc` package is not a dependency of `net`, so the call, its envelopes, its metadata and its status are written here.

```blood
Call.new(owner: u64, ask: Ask) -> Call
Call.put(mut c: Call, message: [u8])
Call.finish(mut c: Call)
Call.waiting(c: Call) -> u64

Road.open(line: std.sys.Token) -> Road
Road.start(mut r: Road, move c: Call)
Road.with(mut r: Road, owner: u64, change: (mut Call) -> ()) -> bool
Road.next(mut r: Road, owner: u64) -> Option<News>      // Head · Written(n) · Message · Refused(end) · Over(Status)
Road.lift(mut r: Road, owner: u64) -> Option<Call>
Road.cancel(mut r: Road, owner: u64)
Road.active(r: Road) -> u64
Road.is_open(r: Road) -> bool
Road.pump · hear · fall · note_written · due · expire   // for whoever moves the bytes

Post.open() -> Post fails { std.sys.IoError }
Post.dial(mut p: Post, mut client: net.h1.Client, r: net.h1.Request) fails { Refused }
Post.turn(mut p: Post, until: u64) fails { std.sys.IoError }
Post.waker(mut p: Post) -> std.sys.Waker fails { std.sys.IoError }
Post.rest(mut p: Post) -> Option<Rested>
Post.adopt(mut p: Post, move rested: Rested, stop: std.sync.Atomic<bool>) -> bool
Post.discard(mut p: Post, move rested: Rested)
Post.carry(mut p: Post, parcel: net.r#loop.Parcel) -> bool
Post.is_ready · hang_up · close

wrap(mut out: std.bytes.Bytes, message: [u8])
objection(name: str, value: str) -> str                 // why a row of metadata cannot go out, or ""
belongs_to_grpc(name: str) -> bool
binary(text: str) -> Option<Vec<u8>>
status_of(end: net.h2.End) -> Status
code_name(code: u32) -> str
```

## One worker

A `Road` is one connection and all calls on it, without a socket. A `Post` gives it a socket and one poller.

1. `dial` makes the connection with an HTTP/1.1 client: names, TLS, certificates, proxies and time limits are those of HTTP. It fails with `NoHttp2` when TLS did not agree on `h2`. Without TLS the connection speaks HTTP/2 from the first byte.
2. `road.start` a `Call` with messages or without. `put` and `finish` may come later through `road.with`.
3. `turn(until)` moves what can be moved and sleeps until the line, a `waker` or a deadline has something. Before the next turn ask `road.next(owner)` until it gives `None`: a turn does not wake up for messages that lie here already.
4. After the last call `rest` gives the connection away and `adopt` takes it up again. After 2 seconds it is asked for a sign of life first.

## What an answer means

- `Over(Status)` is the last word. `said` tells whether the server gave the status. Otherwise `message` says what happened: a reset with its name, a lost line, a time limit, a page that is not gRPC. `http` and `page` (at most 4 KiB) hold what a proxy answered.
- `details` are the raw `google.protobuf.Any`s of `grpc-status-details-bin`. Odd details cost only themselves: code and message stay.
- `Refused` comes only when the server said that it did not look at the call and our first messages are still here. `lift` the call and start it on another road, or let it be. Nothing is sent a second time without that.

## Bounds

- 64 MiB for one message, also unpacked. A length that is larger ends the call before a byte is kept, and a packed message stops growing at the limit.
- The server gets new room only for messages that were taken with `next`, so a slow reader keeps it waiting. A message larger than the window gets room for the rest once the reader has asked.
- 256 KiB of ours wait at the socket. Up to 4 MiB of sent messages are kept until the server has answered, in case the call has to begin again.
- A cancel, a deadline and a dropped page send `RST_STREAM CANCEL`. No deadline is set unless `Ask.timeout_ns` is.

`net.grpc.call.peer` is a server for tests. Nothing in the app uses it.

Release on this Mac, 2026-12-30, against the test server in the same process, 16 bytes per message ([speed_tests.blood](speed_tests.blood)):

| What | Result |
|---|---|
| First call with its connection | 0.57 ms |
| 20,000 unary calls one after another over one line | 53,151 per second, 18 µs each |
| 50,000 unary calls, 64 at once over one line | 242,268 per second |
| Server stream of 100,000 messages | 25 ms, 3.96 million per second |
