# K2 localhost fixtures

Run from the workspace root. Use a fresh, empty directory for each collection.

```sh
mkdir -p bench/server/.blood bench/dataset/.blood
tools/blood.sh build bench.dataset.main --opt 3 -o bench/dataset/.blood/dataset
bench/dataset/.blood/dataset nested bench/dataset/.blood/tree
bench/dataset/.blood/dataset slow bench/dataset/.blood/slow
bench/dataset/.blood/dataset realistic bench/dataset/.blood/flow
tools/blood.sh build bench.server.main --opt 3 -o bench/server/.blood/server
bench/server/.blood/server 4
```

The server listens only on 127.0.0.1 port 18080. Stop with Ctrl-C. For V7's extra zero-delay run, use `bench/server/.blood/server 4 immediate`. Both modes accept 1–10 workers. Each worker has one kqueue via Blood's Poll and a FIFO for the fixed delay. A mutex orders state changes across workers. A relaxed atomic counts workload requests. Send `curl -X POST http://127.0.0.1:18080/reset` between runs while idle. Inspect `curl http://127.0.0.1:18080/stats` for the count and stateful processing order. Both control routes are excluded from the count.

| Endpoint | Fixture |
|---|---|
| GET /fast, GET /slow | 11 bytes of JSON `{"ok":true}`, immediately or after 20 ms |
| GET /big | 50,000,000 bytes, numeric array with line breaks |
| GET /big-line | 50,000,000 bytes, a single JSON string |
| GET /big-deep | 50,000,000 bytes, numeric array nested 512 levels |
| POST /login, GET /me | Returns a synthetic bearer token and session cookie. Either authenticates /me. |
| POST, GET, PUT, DELETE /items/{id} | Create with status 201, fetch, replace, remove. The supplied JSON is stored verbatim. |
| POST /counter | Returns the incremented integer starting at 1. |

All stateful responses use the same delay as /slow. This is a fixture for HTTP/1.1 clients using Content-Length. Requests are limited to 16 KiB including headers. Transfer-Encoding and Expect are rejected. Allow up to 1,024 live items with 1–64 ASCII letters, digits, underscores or hyphens per ID and 4 KiB per value. Storage is reserved before listening. Keeping over 1 MiB of order history without resetting or fetching a larger stats snapshot can grow a buffer.

The tree has 10 groups × 10 sets × 50 requests. Slow has 1,000 independent GETs. Flow has login, /me, 249 CRUD cycles and two increments in sequence. The collection script supplies a prefix, and response scripts pass the token and item ID. Reset first and run in meta.seq order. Script syntax follows the original collection's echo JSON, bearer header, scripting/api/res/getStatus and collection.bru files.

## TLS 1.3

**Blood TLS is unaudited. Use this localhost fixture only with throwaway keys and synthetic data.** The HTTPS binary binds only IPv4 loopback, port 18444. There is no address option. The plaintext binary stays on 18080. Each process has its own state.

From the workspace root, with port 18444 free, run

```sh
bench/server/tls13.sh build
bench/server/https.sh 1.3 4
```

The launcher prints the CA path to stdout. In another terminal set `ca` to that path and run

```sh
curl --noproxy '*' --cacert "$ca" https://127.0.0.1:18444/fast
/opt/homebrew/bin/openssl s_client -connect 127.0.0.1:18444 -tls1_3 -alpn http/1.1 \
    -CAfile "$ca" -verify_ip 127.0.0.1 -verify_return_error -brief </dev/null
```

The launcher uses /opt/homebrew/bin/openssl to generate a private P-256 test CA and a leaf for IP 127.0.0.1 and DNS localhost under `$TMPDIR`. Stop with Ctrl-C. Exit, INT, HUP and TERM remove the directory. No keychain changes or sudo. The optional `immediate` argument following the worker count works like HTTP.

The offline build stages the shared reactor and routes, the TLS sources in `tls13/*.blood.in` and Blood 0.0.26's local tls and verify packages under `.blood/`. This keeps the shared bench manifest and lock untouched. In this version `TlsHandshake` is the client API. The server uses `TlsServer.handshake`, `ServerHandshake.step` and `Session` directly. ALPN offers only `http/1.1`. Each worker uses the same single Poll and delay FIFO as HTTP. A slot keeps partial records and pending output across wakes. Large replies are sealed from shared storage one 16 KiB chunk at a time.

Stop manually started servers before running the automated checks or the sweep. The sweep starts its own server and measures the Blood PID in `server.pid` separately from the shell launcher.

```sh
bench/server/tls13.sh test
bench/server/tls13.sh check
bench/server/tls13.sh lint
bench/server/check-tls13.sh
bench/oha/run.sh tls1.3 full
```

See [measurements and Blood lessons](measurements.md) for the local CPU comparison, handshake timing and test output.

## TLS 1.2

`bench/server/https.sh` starts macOS Apache on https://127.0.0.1:18443/fast with TLS 1.2 (its LibreSSL has no TLS 1.3). Use it for correctness only, not for speed: at about 50,000 req/s Apache already used 6 to 7 cores while `oha` used less than one, and at 500 connections it closes a few connections that are still in use. Its stdout gives the temporary CA path. Use it with `--cacert`. Keys and the document root stay under a private directory in `$TMPDIR` (Apache cannot read /Volumes) and are removed on normal exit, INT, TERM or HUP. No trust-store changes are required.

## Checks

```sh
tools/blood.sh test bench/server/reactor_tests.blood bench/server/routes_tests.blood bench/dataset/generate_tests.blood --release
tools/blood.sh check
tools/blood.sh lint
bench/dataset/smoke.sh
bench/server/smoke.sh
bench/server/check-https.sh
bench/server/reference.sh
```

The last command stages the pinned packages in a temporary workspace for an offline comparison. It times parsing, handling and draining a fixed request in memory. The stock handler writes a fixed response unconditionally. The benchmark handler also routes and counts it. Both compare all output bytes and run 200,000 iterations per sample after one warm-up sample. This isolates dispatch from kernel and socket costs. The general http.Handler requires the entire response in tx before it returns. The deferred worker path occupies a worker, and deferred streams close the connection. The benchmark loop can also defer keep-alive replies and send shared large bodies at an offset.
