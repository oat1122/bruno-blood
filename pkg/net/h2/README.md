# HTTP/2 worker API

One worker, the carrier, owns every HTTP/2 connection of a hub. The other workers make connections with their own `net.h1.Client`, so proxies, client certificates, the race between addresses and the time limits are those of HTTP/1.1. When a connection speaks HTTP/2 the worker hands it over, and from then on many workers share it. Answers are delivered on the worker that sends. The [crew fixture](crew_tests.blood) shows providers, forks and teardown.

```blood
Lines.new(seats: u64) -> Lines
Lines.seats(lines: Lines) -> u64
Lines.stop(lines: Lines)
Lines.release(move lines: Lines)
sit(seat: Seat, move waker: std.sys.Waker)
rise(seat: Seat)
carry(lines: Lines)
    needs { net.r#loop.Transport, std.sys.Poll, std.sys.Net } fails { std.sys.IoError }
send<S: net.h1.Stream + Follow>(mut c: net.h1.Client, seat: Seat, r: net.h1.Request, only: bool, mut stream: S) -> Ended
    needs { net.r#loop.Transport, std.sys.Poll, std.sys.Net }

Follow.note(mut s: Self, note: Note)
Follow.place(s: Self) -> str
```

- Fork `carry` once, under transport layers of its own. Each worker opens a client, takes `Seat { lines, number }` with a number of its own below `seats`, and calls `sit` with the waker of its client. Order at the end: every worker calls `rise` and closes its client, then `Lines.stop`, join the carrier, `Lines.release`. Requests still on their way when it stops end as if their connection had broken.
- `r` is the [request](../h1/request.blood) of HTTP/1.1. `only`: nothing but HTTP/2 will do. That also means prior knowledge for a clear text address (`h2c`). Without it the TLS layer has to offer `h2` and `http/1.1` itself (`WireOptions.offer_h2` for `mac.tls`).
- Start with `Client.begin`, which sets the time limit and the count of attempts for the whole send, however many calls that takes. [Ended](send.blood) says how it goes on. `Done(outcome)`: over, with an answer or with a fault. The server may have chosen HTTP/1.1; the same connection went on with it, nothing was dialled twice. `Old`: go on with `Client.go_on` and offer only `http/1.1`. No answer came yet. The server wants it so, which is remembered for 10 minutes, the client still holds a connection of HTTP/1.1 to it, or HTTP/2 cannot carry the request. `Again`: no server has handled it, but its body came from `upload` and has to be read from the start. Call `send` once more.
- [Note](follow.blood) is what HTTP/1.1 has no word for: on which connection the request goes and how many went before it, when all of it was written, GOAWAY with its text, that it goes out again, and how it ended when that was not with an answer. `name_of(code)` is the name of an error code, `words_of(status)` the usual words of a status, which HTTP/2 does not send.
- One connection carries what the server allows with `MAX_CONCURRENT_STREAMS`, at most 1000. One more is made only when all are full. Workers that start together for the same server, proxy and certificate wait for the dial of the first. If that fails, each finds out alone why.
- Both versions share one rule for sending a request once more, [net.h1.may_repeat](../h1/again.blood), and one count, `Outcome.tries`. It never goes out again after something of an answer has come, be it only a 103, and never more than 3 times in all, over whatever versions and connections.
  - The server says that it did not handle the request: GOAWAY with a smaller number, REFUSED_STREAM, or a stream ended with HTTP_1_1_REQUIRED. Then it goes out again, whatever its method.
  - Nobody knows, because the connection broke. A request that a GOAWAY counts in belongs here, whatever the code of that GOAWAY. Then it goes out again only once in a send, only when the connection was there before, and only for a method that does no harm twice, with a body in memory.
- `Outcome.accepted` counts the bytes of every attempt that were written, also when the answer came first or somebody gave up.
- The body goes out in pieces of 16 KiB, one request after the other, with at most 256 KiB waiting for the connection. Of an answer up to 4 MiB may lie here until its worker takes them, so a slow reader stops only its own answer, never the others on the connection.
- A cancel is a RST_STREAM. The others on the connection go on. If the server has said nothing for a second when somebody gives up, it gets a PING, and nobody else gets on that connection before it answers: a connection that died without a word, as when this Mac slept, looks just like that. A connection without requests costs no turn of the poller. It gets a GOAWAY after 30 seconds and closes once that is written. When the carrier stops, all connections together get 100 ms for that.
- When a connection takes no more bytes, what its server had said is read, and then all requests on it end at once. No event has to come for that.

## What a server may do

| The server | What happens |
|---|---|
| answers `204` with a `content-length` | taken as an empty answer, whatever the length says (RFC 9113, 8.1.1), also when it names the `204` by its number in the header table. With a body the request ends with `Broken(.Length)` |
| answers with a status above 599 | taken as it is, up to 999 |
| sends a bad header, more or less than it announced, or more than the window | that request ends with `Broken`, the others go on |
| ends a stream with NO_ERROR after the headers of an answer | the answer counts as complete, and what is left of the request stays here. But a `content-length` is a promise: when bytes of it are missing, the request ends with `Broken(.Length)` |
| refuses a stream after an answer has begun, be it only a 103 | that request ends, and is not sent again |
| ends a stream with ENHANCE_YOUR_CALM | that request ends, and no other goes on this connection |
| wants HTTP/1.1 for a request it did not handle (code 13 on a stream, or in a GOAWAY with a smaller number) | `Old`. A fault when nothing but HTTP/2 will do, after 3 attempts, or once an answer has begun |
| wants HTTP/1.1 in a GOAWAY that counts the request in | the request goes on, and the next ones use HTTP/1.1. If the connection ends without an answer, that is a broken connection |
| says goodbye more than once | each GOAWAY is told with its own number, code and text, up to 16 |
| sends more than 64 KiB or 2000 fields of headers | that request ends |
| sends more than 64 CONTINUATION frames, or 100,000 frames in a row that bring nothing forward | the connection ends |
| answers in HTTP/1 where HTTP/2 was forced | `Foreign` |
| sends on and on but does not read | the connection ends when 2 MiB of our answers wait for it |

## Headers

`head(r)` translates and checks a request. Names go out in small letters and `Host` becomes `:authority`. `Connection` and every header it names, `Keep-Alive`, `Proxy-Connection`, `Transfer-Encoding`, `Upgrade` and `HTTP2-Settings` stay behind, `TE` unless it says `trailers`. `shown(r)` gives the same for a person to read, and the names that stayed behind. `Expect: 100-continue` holds the body back for up to one second. `CONNECT` is not carried.

## Session and Line

For whoever has a connection of its own, like gRPC and the load run. [Session](session.blood) is one connection as bytes in and bytes out, without a socket and without a clock. [Line](line.blood) is a session on a transport.

```blood
Session.open() -> Session
Session.start(mut s, owner: u64, move fields: Vec<http.H2Field>, end: bool) -> u32 fails { net.h1.Fault }
Session.credit(s, id: u32) -> u64
Session.push(mut s, id: u32, bytes: [u8], end: bool) -> bool
Session.look(mut s, mut rx: [u8])
Session.next(mut s, rx: [u8], mut at: u64) -> Option<Event>
Session.release(mut s, id: u32, bytes: u64)
Session.cancel(mut s, id: u32, code: http.H2Code)
Session.knock(mut s)
Session.leave(mut s)
Session.abandon(mut s) -> Vec<u64>
Session.settled(s) -> bool    Session.most(s) -> u64    Session.room(s) -> u64    Session.active(s) -> u64
Session.text(s) -> str        Session.is_old(s) -> bool

Line.open(id: std.sys.Token) -> Line
Line.flush(mut l, mut io: net.r#loop.Connections)       needs { net.r#loop.Transport }
Line.fill(mut l, mut io, mut buf: std.bytes.Bytes) -> Fill    needs { net.r#loop.Transport }
Line.ready(mut l)
Line.waiting(l) -> u64
Line.is_out(l, mut io) -> bool                          needs { net.r#loop.Transport }
part(mut io, move lines: Vec<Line>)                     needs { net.r#loop.Transport }
```

- `owner` is any number; events come back with it. After each read: `look` once, which `Line.fill` has already done, then `next` until it is `None`. `Body` points into the buffer that was handed in.
- Every request ends exactly once: with `end`, `Trailers` or `Over`, or among the owners that `abandon` gives after `Failed` or when the connection is gone.
- Call `release` for body bytes that were dealt with, or the server stops after 4 MiB.
- `knock` sends a PING. The server's answer is no event, but `fill` gives `Bytes` for it.
- `fill` gives `Deaf` when the server sends on and on but does not read what we answer. End the line then.
- `text` has what the server wrote into the GOAWAY that the last `Leaving` told of.
- End a line when `mute` is set: `fill` until it gives something else than `Bytes`, then close it. There may be no event for it.
- Before closing: `leave`, then `flush` until `is_out`. `part` does that for many lines at once and closes them, for at most 100 ms.

## Load run

`net.h2.load.drive` is the driver of `net.pool` over HTTP/2: the same plan, schedule, samples and report, one thread and one poller. `Plan.connections` is the number of requests at once here.

```blood
Load { plan: view net.pool.Plan, secure: bool = false, streams: u64 = 0, lines: Option<view std.sync.Atomic<u64>> = .None }
drive(mut io: net.r#loop.Connections, load: Load, stop: std.sync.Atomic<bool>, observe: [net.pool.Sample] -> ()) -> net.pool.Report
    needs { net.r#loop.Transport } fails { std.sys.IoError }
```

- `streams` is the number of requests at once on one connection, so there are `connections / streams` connections. 0 means as many as the server takes, at most 100: the driver starts with one connection and makes the others once the server has sent its SETTINGS. Each request goes to the connection with the fewest.
- `secure`: the server has to choose HTTP/2 while the connection is made, else the requests fail with `Protocol`.
- A request that no server has handled goes out again by the rule of a send, and counts once, with the bytes of every attempt. A run stays with its version, so a server that wants HTTP/1.1 turns the request down (`Protocol`).
- `Expect: 100-continue` holds a body back as in a send.
- A time limit ends the request, not the connection. Only when the server has said nothing for half of that time do the next requests get a new one.
- `Report.lines` is the largest number of connections open at once. `lines`, when given, goes up by as much while the run goes on, and several runs can share it.

## Numbers

Release builds on an M4 with nothing else running, 30 December 2026, against `net.h2.peer` in the same process and without TLS.

| | HTTP/1.1, 16 connections | HTTP/2, 1 connection, 16 at once | HTTP/2, 1 connection, 100 at once |
|---|---:|---:|---:|
| 1,000 GETs to a server that takes 20 ms, 15 rounds | 1,688–1,728 ms | 1,399–1,426 ms | 248–259 ms |

| Load run, one thread, answers of 11 bytes, 9 rounds of 3 s | Requests per second |
|---|---:|
| 50 at once, 1 connection | 586,317–598,733 |
| 50 at once, 5 connections | 936,663–955,967 |
| 500 at once, 5 connections | 1,066,867–1,083,400 |

HTTP/1.1 is answered by a server of its own here, with a thread for each connection, so a small difference says nothing. With 500 at once the one thread of the test server is the limit. A connection without requests holds 6.6 kB of ours, whatever TLS adds. The commands are at the top of [speed_tests](speed_tests.blood) and [load/speed_tests](load/speed_tests.blood).

`net.h2.peer` is a server for tests and measurements on this Mac. Nothing in the app uses it.
