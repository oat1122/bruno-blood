# WebSocket client

Use `request.websocket` for a collection's WebSocket job. Dispatch that job here instead of sending it to `request.send.Sends`. A socket owns a worker until its final event.

## Main

1. Create one `hub = request.websocket.Hub.new(count)`. Fork `request.websocket.resolve(hub)` under the application's DNS provider. Fork `count` workers alongside it. Extra opens wait in order for a worker.
2. Provide the same clock, filesystem, networking, poller, randomness, secrets and cookie jar as HTTP. Inside the macOS system provider, run the following once **per worker**.

```blood
let link = request.send.Link.new()
defer link.release()
provide { net.r#loop.Tcp, mac.tls.Tls(link.options, link.report), mac.tls.Keys } {
    request.websocket.work(hub, link)?
}
```

3. Provide `request.websocket.Sockets.Live(hub)` to the window and its event readers. Give the layer a view of the hub. Keep the window thread out of `next`.
4. Call `hub.stop()`, join workers, resolver and readers, then consume the hub with `hub.release()`.

```blood
Hub.new(count: u64) -> Hub
Hub.stop(hub: Hub)
Hub.release(move hub: Hub)
resolve(hub: Hub) needs { std.sys.Dns }
work(hub: Hub, link: request.send.Link) fails { std.sys.IoError }
fill(message: model.Message, mut scope: request.vars.Scope) -> str
Sockets.open(move job: request.send.Job) -> model.contract.SendId
Sockets.say(id: model.contract.SendId, move message: Said) -> bool
Sockets.enqueue(id: model.contract.SendId, move message: Said) -> Result<(), Refusal>
Sockets.next(id: model.contract.SendId) -> Option<Event>
Sockets.close(id: model.contract.SendId, code: u16, reason: str) -> bool
Sockets.cancel(id: model.contract.SendId)
Sockets.is_over(id: model.contract.SendId) -> bool   // nothing more goes over it; events may still be unread
Event.is_last(e: Event) -> bool
```

## One line

- Pass the request and its normal HTTP context, layers and supplied secrets to `open`. A missing scheme uses ws for localhost, its subdomains, 127.0.0.1 and [::1], wss elsewhere. HTTP(S) maps to WS(S). Offer comma-separated protocols in `Sec-WebSocket-Protocol`. The handshake supplies its own upgrade headers and ignores empty protocol fields. The client offers `permessage-deflate; client_max_window_bits`. The 64 MiB cap applies before and after inflation. A login in the address supplies Basic authentication when no Authorization header was set. An inherited timeout of zero defaults to 30 seconds. Explicit zero disables the deadline.
- Send `Said.Text(str)` or `Said.Binary(Vec<u8>)`. For a saved message call `fill` just before `say` using the current scope. Only JSON uses JSON escaping. The queue accepts messages before the handshake. A false return means refusal. Use `enqueue` to distinguish `TooLarge`, `Full` and `Closed`. The limits are 64 MiB per message, 64 MiB of outstanding payload and 65,536 queued commands. Unread Said items count against the output limits until the reader takes their batch.
- One reader per ID calls `next` until the unique terminal event. A later call returns `None`. Drain even if the window hides the line. `Started` precedes connection attempts. `Aimed { address }` follows once the handshake is prepared: the address of the opening request for people, filled in with the values that go out, not encoded, the secrets of variables hidden. A login or key typed in the address itself is still in it, so mask it by name before you show it. `Connected` and possibly `TlsDone` precede `Opened { status, headers, protocol, timing }`. Empty protocol means none selected. A refusal emits `Refused { status, headers, body }` followed by `Failed`. Body preview is at most 64 KiB.
- `Batch(Vec<Item>)` groups `Said` after transport acceptance, `Heard`, `Ping` and `Pong`. Timestamps and optional Pong round trips are monotonic nanoseconds. A backlog of 1 MiB or 4,096 items pauses reads at the next read boundary. Output and Close can still be sent. Messages contain their actual bytes and can contain secrets.
- Zero `keep_alive_ms` leaves the connection idle without a timer. Otherwise one Ping at a time waits up to ten seconds for a matching Pong while reads are enabled.
- `close` returns false for an invalid code, a reason longer than 123 UTF-8 bytes, or a line already closing or gone. A refusal leaves queued messages alone. Codes 1000–1003, 1007–1014 and 3000–4999 are valid. A successful `close` before `Opened` interrupts the opening immediately. Messages already accepted by `say` go unsent even though `Closed` carries the caller’s code and reason. After `Opened`, accepted messages precede Close and the five-second reply timer pauses while the inbox is full. `Closed { code, reason, by_us }` uses 1005 for a Close without status and 1006 for transport loss or timeout. The peer’s Close reason passes through the same veil as the upgrade response. Protocol violations end with `Failed`. Cancel discards the unread backlog and wakes both sides with `Cancelled`.

## For the parts that only know HTTP

`plain.blood` lets the variables page, the questions and the search for secrets work with a WebSocket request.

```blood
request.websocket.plain(job: request.send.Job) -> request.send.Job
request.websocket.alone(move job: request.send.Job, message: model.Message) -> request.send.Job
request.websocket.is_alone(job: request.send.Job) -> bool
request.websocket.worded(job: request.send.Job) -> (str, Vec<str>)
request.websocket.token_key(job: request.send.Job) -> Option<model.contract.SecretKey>
```

- `plain` gives a GET with the messages as its body. Ask it for `inputs()`, `prompts` and the names of secrets, never send it.
- `alone` makes the job of one message over an open connection. It holds no question and no secret of the handshake. `worded` fills its message in and names the secrets that nobody has. Do not send a message that lacks one.
- `token_key` tells where the token of OAuth 2.0 is kept, so that the sign-in can run over HTTP before `open`.

## Wire

```blood
net.websocket.handshake(mut client: net.h1.Client, w: model.contract.WireRequest, via: Option<net.proxy.Via>) -> net.websocket.Answer
net.websocket.run(mut client: net.h1.Client, answer: net.websocket.Answer, keep_alive_ms: u64) -> net.websocket.End
```

Both can fail with `model.contract.Failure`. Handshake uses an HTTP(S) URL and a tunneled proxy or none. On an accepted 101 pass `answer` to `run` with its negotiated extensions and first frame bytes. Provide [Port](../../net/websocket/port.blood) for commands, activity, capacity and cancellation. Always close the client. The frame machine is adapted from Blood v0.0.26. Its original `http` package is a test dependency for comparison.

The worker checks capacity before each read. It waits on the inbox while full or when unread data or EOF keeps waking a blocked final write. Deadlines are absolute monotonic nanoseconds.

```blood
net.websocket.valid_close(code: u16, reason: str) -> bool
net.websocket.Port.take() -> Option<net.websocket.Command>
net.websocket.Port.post(move updates: Vec<net.websocket.Update>)
net.websocket.Port.room() -> bool
net.websocket.Port.wait(until: u64)
net.websocket.Port.stopped() -> bool
```

The handshake and PAC loader use these HTTP functions.

```blood
request.send.written_out(scope: request.vars.Scope, text: str) -> bool
request.send.login(userinfo: str) -> str
request.send.plain(move text: str) -> str
request.send.address(url: str, options: model.contract.WireOptions) -> Address needs { std.sys.Fs } fails { model.contract.Failure }
request.send.lines(headers: Vec<model.contract.Header>, login: str) -> Vec<net.h1.Header>
```

## Integration notes

- Use the HTTP sign-in flow first for OAuth 2.0. A fresh stored token works in either location. Refresh and interactive sign-in need a public counterpart of `request.send.admit`. To load an AWS profile or an OAuth 1 key file, expose the signer and path portion of `request.send.furnish`. For the full HTTP secret inventory, expose a `Veil` from `request.send.mask_of` and `conceal` for a prepared request. Inline signing uses `request.auth.sign`.
- Direct routes, manual proxies and this Mac use the HTTP transport. PAC accepts file, HTTP and HTTPS addresses. Web scripts are fetched directly with the HTTP connection and trust settings, without the target’s credentials or client certificate. Each opening fetches its own script. The macOS CONNECT failure only provides text. Status and the text preview can be recovered for a recognized refusal, headers cannot. The transport needs to expose the CONNECT head and body and signal completion of asynchronous writes. For a peer Close over TLS or a tunnel the client waits up to 250 ms for the peer to finish.
- Run the release timing tests separately with `tools/queue.sh alone tools/blood.sh test pkg/request/websocket/speed_tests.blood --tag slow --release --show-output` and the filter `-k "with 1 in flight"`, `-k "with 64 in flight"` or `-k "eight idle sockets"`. The first test preserves the baseline order of 10,000 echoes at depth one followed by 10,000 at depth 64. The second starts directly at depth 64 in a fresh process. CPU time is process-wide in 10 ms steps. RSS is the first connection's process delta including its loopback peer with workers already started.
