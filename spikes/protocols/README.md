# S5 · Supplied transports on Blood 0.0.26

## Answers

[Exact run and assertions](EVIDENCE.md)

1. **Yes, TLS with ALPN h2.** One connection carried 101 simultaneous streams. One reset, 50 GET and 50 POST replies, duplicate ordered headers, trailers and GOAWAY all passed.
2. **Yes, prior knowledge.** The same assertions passed over a supplied clear TCP fd with the HTTP/2 preface and no Upgrade.
3. **Yes, ws and wss.** Both passed text, binary, Ping/Pong both ways, fragmented text, custom header, soap subprotocol, 10,485,760-byte echo, Close 1000/bye and abnormal EOF.
4. **Yes for the tested gRPC scope.** The four RPC shapes, text and binary metadata, rich error, deadline, cancel, reflection v1 and runtime proto3 file passed over Apple TLS. The prefixed method path test confirms the Blood validator rejects an extra segment.
5. **Partly for S7.** A single Blood event loop drove all three protocols concurrently via S1's raw ring with zero lost events. The synchronous service adapters still wait per connection. The batch enqueued 101 streams with 975 allocations, including fixture construction.

Run from the worktree root on macOS with the pinned compiler, local package sources and Homebrew OpenSSL already present.

```sh
sh spikes/protocols/lab.sh
```

The lab stages an isolated workspace under `.blood/lab` in this folder. This leaves the coordinator's conflicted root lockfile alone. The peer listens on an ephemeral 127.0.0.1 port. The runner uses `bench/server/certificates.sh`, trusts that temporary CA in process, and removes the temporary directory on exit. No proxy or Keychain import. The two processes use the same Blood executable. The peer uses Blood TLS 1.3 and the client uses Network.framework. These are scripted peers for the cases below. They don't establish interoperability with a third-party implementation.

## What to keep

| Protocol | Blood package reused | Own code needed |
|---|---|---|
| h2 and prior knowledge | `http.H2Conn` streaming mode, HPACK, SETTINGS, flow control, RST_STREAM and GOAWAY | Feed received slices, preserve the cursor, route stream IDs, release credit, drain output and enforce transport deadlines. Keep the ordered field vector. |
| ws and wss | `http.WsConn.from_socket` for a raw TCP fd through `http.Socket.from_fd`. `http.WsClient` for Apple TLS. Peer uses Blood's frame codec and accept-key helper. | Supply the handshake nonce and fresh masks, drain TX and pending replies, report EOF, set size limits. The peer scripts a 101 reply. |
| gRPC | `grpc.request_headers`, `CallState`, `Deframer`, metadata, status, trailers and envelope codec on `H2Conn` | Own the call table, timers, reset dispatch and transport. The sequential fixture handles one RPC at a time. |
| Schema and reflection | `proto.gen.build_schema_grpc`, descriptor set reader/writer, `proto.Reader` and `Writer` | Encode v1 ListServices and FileContainingSymbol, extract the service and method list, map the runtime string field. |

### Why the high-level paths stop

Paths below are relative to `/Volumes/SSD1TB/caches/blood-src/v0.0.26/pkg/`.

* `http/h2/socket.blood` constructs the client through its own dialer. Its fd-taking `accept` is server-side. `http/h1/socket.blood` accepts a real fd or a `tls.io.Stream`. Neither is an `http.TlsStream`. The S1 token represents a Network.framework connection.
* `http/client/ws_client.blood` takes that concrete Socket for `WsConn`. The lower-level client already handles fragmented messages, close validation, masking and automatic reply state. Defaults are 1 MiB per frame and 4 MiB per message. The probe sets both to 10 MiB.
* `grpc/channel.blood` calls `H2Socket.connect` internally. `grpc/protocol.blood` checks the path through `http.h2.grpc_path_bytes_ok` in `http/h2/fields.blood`. An extra path prefix fails validation. Supporting case-sensitive subpaths requires adapting the outgoing :path or changing that validator.
* `proto/gen/` supplies schema APIs at runtime. This fixture covers one proto3 file, one service and one string field. No generated bindings, general JSON mapping, import search, proto2 or v1alpha fallback were exercised.

### S7

The ordinary cases use bounded synchronous calls for clarity. `mac/sender.blood` waits on a private bell per Link. Handshake, read, waiting for the preceding write and closing can all occupy the caller. `Socket`, `WsConn.next_event` and `grpc.Channel.recv` can wait internally too. The TLS service has no readiness subscription. Network.framework, dispatch and trust evaluation also run system work outside the application loop.

`loop.blood` uses the S1 callback ring and one shared kqueue wakeup directly. The peer withholds gRPC completion until a WSS Pong has triggered a text acknowledgement. GET and gRPC share one h2 connection. Only the Blood application thread processes protocol state. This small case deliberately has a single short exchange per stream.

For S7, deliver connection events into its readiness queue with slot generations, reserve receive storage per connection, budget work per turn, track pending writes and advance only by bytes accepted. Cancel on waiting or failure. Drain callbacks before releasing connections. Keep per-stream timers and backpressure, stop new streams on GOAWAY, and charge stream credit on consumption. Move schema/file loading and large-message conversion off the loop. Measure warmed allocations separately. The ordinary probe's enqueue count includes constructing the fields and bodies. It is not a steady-state benchmark.

## Blood lessons

| Symptom | Cause | Fix in the spike |
|---|---|---|
| `2 != 10` after a Ping interleaved with fragments | One receive delivered Ping and the completed message. The application queued its binary reply before encoding Pong. | Mask and drain pending control replies before queuing the large message. See `ws_client_tests.blood`. |
| Peer saw a shorter Close than expected | `WsClient.encode_next_reply` sends two code bytes for automatic Close acknowledgement. The received event still has the reason. | Verify automatic replies separately. Use `WsClient.close` to send an explicit reason and verify both directions. |
| Reflected method vector differed from source order | `proto/gen/descriptor_write.blood` calls `canon_method_order`, which sorts by name. | Group methods by the two streaming flags, then check all four names. Production dispatch should use fully qualified names. |
| `rejected dot_call` for methods across files | Private receiver types prevented method lookup from the other files. | Export the receiver and method together or keep a private free function in the namespace. |
| `rejected linear_not_consumed` on socket reassignment | An Option containing a linear socket cannot be overwritten even after `take()`. | Move out the entire field and restore it on both paths. |
| `unmarked_copy` advice on Conn, Lane and Route | The fields are machine words which represent owned framework objects and queue storage. | Retain S1's move-only convention. Copying them would allow two owners to release the same resource. |

## Scope and integration

The supplied S1 directory had no README or EVIDENCE file. The source and `results/checks_final.txt` and `results/cancel_v5_20000.txt` were available. The copies under `mac/` change the namespace and callback symbol. The adapter explicitly treats waiting as terminal and the caller closes the failed connection. The lab copies the existing objc member unchanged.

The workspace wildcard already includes this spike. TLS and tls.io are direct dependencies for the scripted peer, so their old transitive grants were removed from the workspace. The schedule grant remains. The coordinator will need to resolve the existing `package.lock` conflict and regenerate that lock offline when integrating. No root workspace check was run against conflict markers.
