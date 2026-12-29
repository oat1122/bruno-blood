# S1 B · macOS TLS from Blood 0.0.26

See [measured results and exact output](EVIDENCE.md). Run from this worktree on Apple silicon with macOS 15 or newer. Only the test IP 127.0.0.1 is used. The nested workspace keeps the lockfile and grants inside the spike. `prepare.sh` stages the unmodified manifest, `objc.blood` and `block.blood` from the pinned local source because the offline cache lacks the full objc package. The existing offline cache supplies http. Its dependency graph includes tls and tls.io. Only http's URL and HTTP primitives are used. All client handshakes, verification and encryption are by Apple.

```sh
cd spikes/tls_b
./run.sh build
./run.sh check
./run.sh functional
./run.sh cancel
./run.sh connect
./run.sh transport
./run.sh proxy
./run.sh bench
```

Each script queues its own work. Build again after source changes. The wrapper uses release mode, refuses downloads, makes fresh test credentials inside a private temporary directory and cleans them up at exit. Ports 54832 through 54834 must be free. No privilege elevation or trusted-root changes are needed.

## What to inspect

* T1a through T1e, h2 and slow POST run in `functional`. T1b forces each version with authentication disabled. The cancellation and load fixtures also disable peer checks. With verification enabled, the dispatch callback retains the trust and completion handles. The caller evaluates an SSL policy for the requested host with network fetches disabled and resolves the completion **during** the handshake. The test CA is the only anchor in the custom case. The negative tests require the specific SecTrust code, a Network error before ready, a TLS alert on the server and zero plaintext bytes. The IP is always the TCP destination, including the deliberately wrong peer name.
* The PFX import requires kSecImportToMemoryOnly and kCFBooleanTrue. Before and after it, separate processes search for the fixture certificate and key label and query the keychain using the fixture public key's application label. No enumeration of unrelated credentials is needed.
* The adapter consumes a stream minted for an already verified connection. It supports one sequential HTTP/1.1 exchange, with one pending operation and issuer validation. The enclosing scope owns cancellation and release. New handshakes on that layer return errors. A successful send submission consumes all supplied plaintext. The 8 MiB POST times out waiting for an empty flush, retries only that flush and checks the entire plaintext byte count and the server's request count.
* `native` tests nw_proxy_config_create_http_connect on loopback. `connect` tests the explicit client framer against a local socket. It checks the CONNECT line, no TLS after HTTP 407, and a TLS ClientHello after HTTP 200. The listener then closes without forwarding. `proxy` requires a 200 CONNECT access-log entry from Apache and a verified HTTPS GET through the tunnel. Proxy failover is disabled. ALPN h2 checks the handshake only.
* `cancel` warms up with 250 connections and checks two consecutive batches of 1,000. It starts a receive after ready, force-cancels before HTTP data, requires the interrupted receive and final cancelled event, then releases the connection. It records live descriptors, threads, resident bytes and malloc bytes in use. Any positive final delta fails the strict check.
* `transport` probes Apple's deprecated Secure Transport against dual-version, TLS 1.2-only and TLS 1.3-only servers. Its benchmark uses loopback TCP, nonblocking reads, poll and short writes. It is a comparison probe with peer validation disabled.

## Load method

`bench` uses Apache event MPM and mod_ssl, a fixed three-byte file, no access logging on the load endpoint, and HTTP/1.1 keep-alive. It runs oha --help, then ten rounds, reversing the order on even rounds. Each round holds the queue separately. Each trial primes Apache for one second, starts a fresh client, includes connection setup in the six-second window and drains in-flight responses. Certificate checks are disabled for **both** load clients. Only complete HTTP 200 replies count. A failed load invalidates the run.

The single Blood owner thread multiplexes up to 500 slots. One serial dispatch queue posts 32-byte records into a bounded ring of eight to 4,096 entries depending on concurrency. No per-connection wake descriptor is needed. The producer signals one shared pipe only when the consumer has armed it. One send and receive can be outstanding per slot. Callbacks publish retained dispatch data, not a plaintext copy. The owner maps each contiguous region separately and copies each byte once into the supplied slice. Completion blocks, the immutable GET and reply buffers are reused.

The wrapper uses getrusage(RUSAGE_CHILDREN) for user + system CPU microseconds, voluntary + involuntary switches and max RSS. Each measurement has one child. The allocation delta uses std.perf.heap_allocs() on the Blood owner after the first second. It excludes native framework, dispatch and other-thread allocations. oha has no corresponding counter. RSS is not phys_footprint.

Each run writes raw JSON, counts, resource counters and server snapshots under `out/run.*`. `summary.json` gives medians, ranges and target ratios. A two-process oha 2 × 250 run and server status help assess server headroom. A rate below 0.8 or CPU ratio above 1.5 triggers a separate /usr/bin/sample run and Secure Transport comparison. Compare the negotiated versions in the raw counters. Do not infer a client limit if server saturation is unresolved.

## Blood lessons

* `pkg: package 'objc' is not fully cached` came from the offline package lookup. Staging the two needed Blood modules from v0.0.26 as a local member avoids any download.
* `unsupported construct: layer_step` at provide hid a layer initializer problem. Typed layer bindings with simple non-generic constructor calls worked. Explicitly moving a read parameter produced `moved_read_param` even for Copy data. Pass an owned copy to the layer.
* A wrapped C callback needs two type spellings. The constructor takes a closure, and the returned linear ObjcBlock takes a function type. Borrow the block when passing it to the C function, then release the owner. The framework retains asynchronous callbacks.
* `@c_symbol` gives the address of a pointer-valued global. Load the value once for CF constants and the default message context. The verify completion call uses the LP64 block invoke pointer at byte offset 16 through @indirect with std.Unsafe provided at the entry point. This ABI dependency needs review before product use.
* Network delivered a waiting state with error -9808 on the tested trust refusals. Treat it as terminal here and explicitly cancel. Wait for the final cancelled event before freeing any shared state, then fence the queue before closing the pipe.

The exact direct imports, callback symbols and link frameworks are in [client/package.blood](client/package.blood). The local objc dependency also links Foundation. Libsystem supplies dispatch, Blocks, socket, memory and process APIs.
