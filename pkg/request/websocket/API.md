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
Sockets.close(id: model.contract.SendId, code: u16, reason: str)
Sockets.cancel(id: model.contract.SendId)
Event.is_last(e: Event) -> bool
```

## One line

- Pass the request and its normal HTTP context, layers and supplied secrets to `open`. A missing scheme uses ws for localhost, its subdomains, 127.0.0.1 and [::1], wss elsewhere. HTTP(S) maps to WS(S). Offer comma-separated protocols in `Sec-WebSocket-Protocol`. No extensions are offered. An inherited timeout of zero defaults to 30 seconds. Explicit zero disables the deadline.
- Send `Said.Text(str)` or `Said.Binary(Vec<u8>)`. For a saved message call `fill` just before `say` using the current scope. Only JSON uses JSON escaping. The queue accepts messages before the handshake. A false return means refusal. Use `enqueue` to distinguish `TooLarge`, `Full` and `Closed`. The limits are 64 MiB per message, 64 MiB of outstanding payload and 65,536 queued commands.
- One reader per ID calls `next` until the unique terminal event. A later call returns `None`. Drain even if the window hides the line. `Started` precedes connection attempts, `Connected` and possibly `TlsDone` precede `Opened { status, headers, protocol, timing }`. Empty protocol means none selected. A refusal emits `Refused { status, headers, body }` followed by `Failed`. Body preview is at most 64 KiB.
- `Batch(Vec<Item>)` groups `Said` after transport acceptance, `Heard`, `Ping` and `Pong`. Timestamps and optional Pong round trips are monotonic nanoseconds. A backlog of 1 MiB or 4,096 items pauses reads at the next read boundary. Messages contain their actual bytes and can contain secrets.
- Zero `keep_alive_ms` leaves the connection idle without a timer. Otherwise one Ping at a time waits up to ten seconds for a matching Pong. Close takes a valid wire code and up to 123 UTF-8 bytes of reason. A local Close waits five seconds for the peer. `Closed { code, reason, by_us }` uses 1005 for a Close without status and 1006 for transport loss or timeout. Protocol violations end with `Failed`. Cancel discards the unread backlog and wakes both sides with `Cancelled`.

## Wire

```blood
net.websocket.handshake(mut client: net.h1.Client, w: model.contract.WireRequest, via: Option<net.proxy.Via>) -> net.websocket.Answer
net.websocket.run(mut client: net.h1.Client, first: [u8], keep_alive_ms: u64) -> net.websocket.End
```

Both can fail with `model.contract.Failure`. Handshake uses an HTTP(S) URL and a tunneled proxy or none. On an accepted 101 pass `answer.body` to `run` as the first frame bytes. Provide [Port](../../net/websocket/port.blood) for commands, activity, capacity and cancellation. Always close the client. The frame machine is adapted from Blood v0.0.26. Its original `http` package is a test dependency for comparison.

## Integration gaps

- Use the HTTP sign-in flow first for OAuth 2.0. A fresh stored token works in either location. Refresh and interactive sign-in need a public counterpart of `request.send.admit`. To load an AWS profile or an OAuth 1 key file, expose the signer and path portion of `request.send.furnish`. For the full HTTP secret inventory, expose a `Veil` from `request.send.mask_of` and `conceal` for a prepared request. Inline signing uses `request.auth.sign`.
- Direct routes, manual proxies, this Mac and file PAC use the HTTP transport. Remote PAC needs a public form of `request.send.ask_script` taking the script URL, target, wire options and stop flag without the private HTTP job state. The macOS CONNECT failure only provides text. Status and the text preview can be recovered for a recognized refusal, headers cannot. The transport needs to expose the CONNECT head and body and signal completion of asynchronous writes. For a peer Close over TLS or a tunnel the client waits up to 250 ms for the peer to finish.
- The macOS integration tests need an incoming test dependency grant for `request` with `allow_ffi: true`. The existing test edge in `pkg/mac/package.blood` is the proposed place to grant it. Run the release timing tests with `tools/queue.sh alone tools/blood.sh test pkg/request/websocket/speed_tests.blood --release --show-output`. CPU time is process-wide in 10 ms steps. RSS is the first connection's process delta including its loopback peer with workers already started.
