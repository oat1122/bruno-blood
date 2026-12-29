# S5 evidence · Blood 0.0.26 · macOS · 2026-12-29

From the worktree root. Exit 0. Combined output, including the three lint advisories.

```sh
tools/queue.sh alone sh spikes/protocols/lab.sh
```

```text
pkg: 8 verified dependencies
ok listed=0 picked=5 executed=5 passed=5 failed=0 skipped=0 refused=0
ok: check
app/mac/conn.blood:9:1: advice lint[unmarked_copy] (spike_protocols.mac.Conn): `struct` holds only values that copy, and is not declared `@derive(Copy)` | fix: add `@derive(Copy)` if copying is intended; to keep it move-only, use `linear struct` (must be consumed) or list `spike_protocols.mac.Conn` under `"affine"` in `blood-lint.json`
app/mac/ring.blood:101:1: advice lint[unmarked_copy] (spike_protocols.mac.Lane): `struct` holds only values that copy, and is not declared `@derive(Copy)` | fix: add `@derive(Copy)` if copying is intended; to keep it move-only, use `linear struct` (must be consumed) or list `spike_protocols.mac.Lane` under `"affine"` in `blood-lint.json`
app/mac/route.blood:26:1: advice lint[unmarked_copy] (spike_protocols.mac.Route): `struct` holds only values that copy, and is not declared `@derive(Copy)` | fix: add `@derive(Copy)` if copying is intended; to keep it move-only, use `linear struct` (must be consumed) or list `spike_protocols.mac.Route` under `"affine"` in `blood-lint.json`
ok: built spike_protocols.main -> probe
[TLS-h2]
TLS-h2 connections=1 active=101 reset=1/8 GET=50 POST=50 replies=100 headers=:status/200,x-a/one,x-b/two,x-a/three trailers=x-end/id GOAWAY=201/0 enqueue_allocs=975
[prior]
prior connections=1 active=101 reset=1/8 GET=50 POST=50 replies=100 headers=:status/200,x-a/one,x-b/two,x-a/three trailers=x-end/id GOAWAY=201/0 enqueue_allocs=975
[ws]
ws X-Spike=s5 protocol=soap echo=text,binary ping/pong=both fragmented=split-text echo_bytes=10485760 close=1000/bye
[ws-auto]
ws-auto X-Spike=s5 protocol=soap echo=text,binary ping/pong=both fragmented=split-text echo_bytes=10485760 close=1000/bye
[ws-drop]
ws-drop upgraded=soap EOF=Abnormal
[wss]
wss X-Spike=s5 protocol=soap echo=text,binary ping/pong=both fragmented=split-text echo_bytes=10485760 close=1000/bye
[wss-auto]
wss-auto X-Spike=s5 protocol=soap echo=text,binary ping/pong=both fragmented=split-text echo_bytes=10485760 close=1000/bye
[wss-drop]
wss-drop upgraded=soap EOF=Abnormal
[grpc]
grpc TLS/h2 reflection=v1 service=local.Echo methods=[Unary, Collect, Expand, Chat] echo.proto text_tag=7
/local.Echo/Unary [hi] -> [hi] Code.Ok
/local.Echo/Collect [a, b] -> [a+b] Code.Ok
/local.Echo/Expand [c] -> [c-1, c-2] Code.Ok
/local.Echo/Chat [d, e] -> [d, e] Code.Ok
/local.Echo/Unary [bad] -> [] Code.InvalidArgument
/local.Echo/Unary [wait] -> [] Code.DeadlineExceeded
/local.Echo/Chat [cancel] -> [cancel] Code.Cancelled
metadata=x-test,trace-bin,x-end details=google.rpc.Status+Any deadline=50ms peer_resets=2
[loop]
loop=1 bell=1 TLS=2 GET=200 WSS=pong-before-grpc grpc=OK cancelled=2 lost=0
```

## What the assertions cover

* Both HTTP/2 peers wait for 101 complete requests on one connection before replying. The client checks the reset of stream 1 before handling the remaining headers. The server sends replies from stream 201 down to 3. Each reply has a matching body and trailer. The comparison uses each decoded field's byte name and value in position, before any map conversion. The peer sends GOAWAY with last stream 201 and NO_ERROR. The test checks draining. It does not exercise reconnect or retry.
* The WS and WSS peers verify the custom header, protocol and client masks. They insert a Ping between two fragments of a text message. The clients verify each echoed byte, then initiate a Close with reason. In the auto cases the peer initiates Close with the same reason and verifies the client's code-only acknowledgement. In the drop cases the peer ends the transport just after the upgrade without a WebSocket Close. This simulates loss of the protocol peer, not a network black hole.
* Reflection uses a live v1 bidirectional call. The client sends ListServices, then FileContainingSymbol for the returned name, then parses the descriptor. The file loader reads echo.proto when the process runs. Both paths must agree on service, method names by streaming shape and field tag. A separate test changes the tag to 42. The peer is a one-service fixture.
* Chat waits for a response before sending the second message. The peer verifies the request's text and binary metadata. The client checks echoed metadata, trailing metadata and exact serialized status details including an Any. The peer holds the wait request open, checks grpc-timeout and requires an HTTP/2 CANCEL. The second CANCEL follows one successful Chat exchange. The client waits for GOAWAY from the peer after the final reset.
* The combined case uses two Network.framework connections, one callback lane and one Blood consumer. The peer gates the unary response on a WSS acknowledgement. The client verifies the Pong arrives before RPC completion, both connections report cancellation, and the ring loses no events. This is a functional ordering check, not a load measurement.

## Regression run before the fixes

```sh
tools/queue.sh alone sh spikes/protocols/lab.sh test
```

```text
pkg: 8 verified dependencies
query-v2 test scope=reaching
spike_protocols.coalesced ping and final continuation put pong ahead of application data (depth 0, Direct) native
  fail cases=1: blood failure: assert failed in spike_protocols:spike_protocols.coalesced ping and final continuation put pong ahead of application data (app/ws_client_tests.blood:22)
2 != 10

  rerun: blood test 'spike_protocols.coalesced ping and final continuation put pong ahead of application data' --engine native
spike_protocols.reflected methods map back to the fixture order regardless of descriptor order (depth 0, Direct) native
  fail cases=1: blood failure: assert failed in spike_protocols:spike_protocols.reflected methods map back to the fixture order regardless of descriptor order (app/schema_tests.blood:36)

  rerun: blood test 'spike_protocols.reflected methods map back to the fixture order regardless of descriptor order' --engine native
listed=0 picked=5 executed=5 passed=3 failed=2 skipped=0 refused=0
```
