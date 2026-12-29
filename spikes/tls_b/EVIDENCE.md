# S1 B results · 2026-12-29

Blood 0.0.26 release on arm64 Darwin 27.0.0. No project C or Objective-C source, no keychain writes and no external server. See the [run instructions and Blood lessons](README.md).

| Question | Result | Evidence |
|---|---|---|
| T1a | Yes | Both configure blocks ran with non-null parameters. |
| T1b | Yes | OpenSSL forced to TLS 1.2 and 1.3 returned 200. Apple metadata gave 0x0303 and 0x0304. Peer authentication was off for these two GETs. |
| T1c | Yes | System roots rejected the unknown CA with -25318, wrong name gave -67602 and expiry gave -67818. Each peer saw TLS alert 46 and zero decrypted request bytes. The same receiver captured the exact 60-byte GET with the added anchor. |
| T1d | Yes | No identity failed with -9829. The memory-only PFX passed OpenSSL -Verify 1. Separate before/after queries found no matching cert, key label or public-key hash. |
| T1e | Yes | One verified stream through http.HttpStream.open_tls returned 200 with 4,812 body bytes. |
| T1f | Partly | ALPN h2 passed. The native proxy sent zero CONNECT bytes. The explicit framer sent CONNECT and started TLS after 200 only. Apache could not start to test forwarding. Both 1,000-cancel batches interrupted every read and closed every connection. FDs and threads stayed at six. RSS grew 384 KiB then 32 KiB. |
| Accepted writes | Yes | A flush timed out after acceptance. Retrying only the flush delivered one POST and exactly 8,388,673 bytes. |
| Secure Transport | Partly | Setting maximum TLS 1.3 returned -9830. With the server offering both versions, and with 1.2 only, it negotiated 1.2. The 1.3-only handshake failed with -9836. Speed unmeasured. |

**Recommendation.** Keep Network.framework for the next integration trial. The strongest evidence is the refusal test with its positive control. The largest open question is cost at 500 connections. The code also depends on the Darwin LP64 block invoke layout, and the strict memory check still fails. Use Secure Transport only as a TLS 1.2 comparison.

## Speed

| Connections | Network.framework req/s | oha 1.17.0 req/s | Client CPU µs/req | Switches/req | Peak RSS | Allocations/req after warm-up |
|---:|---:|---:|---:|---:|---:|---:|
| 1 | blocked | blocked | — | — | — | — |
| 50 | blocked | blocked | — | — | — | — |
| 500 | blocked | blocked | — | — | — | — |

The server could not open its configuration. No elapsed load trials, threshold verdict, profiler result or server bottleneck conclusion are available. Ran `/Volumes/SSD1TB/caches/bench-rivals/dl-oha/oha --help` before the single-request smoke tests. A separate one-request OpenSSL smoke test verified that getrusage reports CPU, RSS and switches for an oha child. It was excluded from the table.

The coordinator commands from this folder are `./run.sh build`, `./run.sh proxy` and `./run.sh bench`. The latter runs the 1, 50 and 500 connection trials, headroom check and conditional profiling and alternative trials. oha allocations are unavailable. Blood allocations cover the owner thread only.

## Exact command output

From `spikes/tls_b`, the final run below prints each integration exit status so that a failure does not hide the remaining results. **native and cancel failed.** The two fixture exchanges in connect intentionally end before an origin handshake. The first capture receives the CONNECT request without replying.

```sh
../../tools/queue.sh bash -c './run.sh build && ./run.sh check || exit; for mode in functional transport connect native cancel; do echo "$mode"; ./run.sh "$mode"; echo "exit=$?"; done'
```

```text
ok: built spike_tls_b.main -> out/client
ok listed=0 picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0
ok: check
ok: 0 lint findings
functional
T1a TLS block called options=true
T1a TCP block called options=true
tls12 trust=0 tls=0x0303 h2=false
GET / HTTP/1.0 200 ok
tls13 trust=0 tls=0x0304 h2=false
GET / HTTP/1.0 200 ok
unknown trust=-25318 state=1 nw_error=-9808 ready=false sent=0
unknown server_alert=46 decrypted_request_bytes=0
anchor trust=0 tls=0x0304 h2=false
GET / HTTP/1.0 200 ok
anchor trust=0 tls=0x0304 h2=false
GET / HTTP/1.0 200 ok
anchor decrypted_request_bytes=60
wrong trust=-67602 state=1 nw_error=-9808 ready=false sent=0
wrong server_alert=46 decrypted_request_bytes=0
expired trust=-67818 state=1 nw_error=-9808 ready=false sent=0
expired server_alert=46 decrypted_request_bytes=0
no-id trust=0 tls=0x0304 h2=false
GET refused nw_error=-9829 response=0
keychain fixture public-key hash SecItemCopyMatching=-25300
keychain before fixture certificate=absent key_label=absent
SecPKCS12Import memoryOnly=true status=0
mtls trust=0 tls=0x0304 h2=false
GET / HTTP/1.0 200 ok
server verified fixture client at depth=0
keychain fixture public-key hash SecItemCopyMatching=-25300
keychain after fixture certificate=absent key_label=absent
adapter trust=0 tls=0x0304 h2=false
HttpStream.open_tls status=200 tls=true body=4812
h2 trust=0 tls=0x0304 h2=true
slow trust=0 tls=0x0304 h2=false
accepted=8388673 flush_timeout=true drained=true
slow server requests=1 bytes=8388673
exit=0
transport
SecureTransport setMax13=-9830 handshake=0 tls=0x0303
SecureTransport setMax13=-9830 handshake=0 tls=0x0303
SecureTransport setMax13=-9830 handshake=-9836 tls=unexpected
TLS1.3-only SecureTransport exit=1
80BF74EE01000000:error:0A000102:SSL routines:tls_early_post_process_client_hello:unsupported protocol:ssl/statem/statem_srvr.c:2121:
exit=0
connect
proxy handshake timeout
      59 connect.log
CONNECT 127.0.0.1:54832 HTTP/1.1
proxy trust=1 state=1 nw_error=71 ready=false sent=0
CONNECT 407 no TLS bytes
proxy trust=1 state=1 nw_error=-9816 ready=false sent=0
CONNECT 200 followed by TLS ClientHello
exit=0
native
native trust=1 state=1 nw_error=61 ready=false sent=0
       0 connect.log
exit=1
cancel
cancel=0 fds=6 threads=6 rss=12664832 heap=1285216
cancel=250 fds=6 threads=6 rss=12959744 heap=1285216
cancel=500 fds=6 threads=6 rss=13041664 heap=1285216
cancel=750 fds=6 threads=6 rss=13058048 heap=1285216
cancel=1000 fds=6 threads=6 rss=13058048 heap=1285216
batch=0 cancelled=1000 interrupted_reads=1000 closed=1000
cancel=1250 fds=6 threads=6 rss=13074432 heap=1286832
cancel=1500 fds=6 threads=6 rss=13074432 heap=1285376
cancel=1750 fds=6 threads=6 rss=13090816 heap=1285376
cancel=2000 fds=6 threads=6 rss=13090816 heap=1285376
batch=1 cancelled=1000 interrupted_reads=1000 closed=1000
exit=1
```

## Sandbox diagnostics

Apache startup and its dependent readiness probes gave the following errors.

```text
httpd: Could not open configuration file /Volumes/SSD1TB/program-files/ME/_worktrees/bruno-blood/bruno-blood-s1-b/spikes/tls_b/tmp.7Ttekj/httpd.conf: Operation not permitted
tail: httpd.log: No such file or directory
curl: (7) Failed to connect to 127.0.0.1 port 54833 after 0 ms: Couldn't connect to server
curl: (7) Failed to connect to 127.0.0.1 port 54833 after 0 ms: Couldn't connect to server
```

The oha debug request to that port ended with `Error: Connection refused (os error 61)`. Other setup diagnostics follow. The shell could not change scheduling priority or open a process-substitution path. The final slow fixture uses an ordinary pipeline. The resource wrapper measures its own child. No elevation was used.

```text
zsh:26: nice(5) failed: operation not permitted
time: sysctl kern.clockrate: Operation not permitted
../checks.sh: line 62: /dev/fd/62: Operation not permitted
```

## FFI

The [exact 125-entry symbol list](client/package.blood#L10-L55) contains 120 direct dynamic imports confirmed by `nm -u out/client`, the test-only `dispatch_data_create_concat`, local callback symbols `s1b_barrier`, `s1b_read`, `s1b_write` and `@indirect` for the system verification completion. Blood generates the block implementation.

Direct imports in the spike manifest, sorted after removing the Mach-O symbol prefix and excluding implicit runtime dependencies

```text
CFArrayCreate CFArrayGetValueAtIndex CFDataCreate CFDictionaryCreate CFDictionaryGetValue
CFErrorGetCode CFRelease CFStringCreateWithCString OSAtomicAdd64Barrier
OSAtomicCompareAndSwap32Barrier SSLClose SSLCreateContext SSLGetNegotiatedProtocolVersion
SSLHandshake SSLRead SSLSetConnection SSLSetIOFuncs SSLSetProtocolVersionMax SSLSetSessionOption
SSLWrite SecCertificateCopyKey SecCertificateCreateWithData SecItemCopyMatching
SecKeyCopyAttributes SecPKCS12Import SecPolicyCreateSSL SecTrustEvaluateWithError
SecTrustSetAnchorCertificates SecTrustSetAnchorCertificatesOnly SecTrustSetNetworkFetchAllowed
SecTrustSetPolicies _Block_copy _Block_release _nw_content_context_default_message bcopy calloc
close connect dispatch_data_copy_region dispatch_data_create dispatch_data_create_map
dispatch_data_get_size dispatch_queue_create dispatch_release dispatch_retain dispatch_sync_f free
getpid getrusage kCFBooleanTrue kCFTypeDictionaryKeyCallBacks kCFTypeDictionaryValueCallBacks
kSecAttrApplicationLabel kSecClass kSecClassKey kSecImportExportPassphrase kSecImportItemIdentity
kSecImportToMemoryOnly malloc_zone_statistics memcpy memmove nw_connection_cancel
nw_connection_copy_protocol_metadata nw_connection_create nw_connection_force_cancel
nw_connection_receive nw_connection_send nw_connection_set_queue
nw_connection_set_state_changed_handler nw_connection_start nw_endpoint_create_host
nw_error_get_error_code nw_framer_create_definition nw_framer_create_options
nw_framer_mark_failed_with_error nw_framer_mark_ready nw_framer_parse_input
nw_framer_pass_through_input nw_framer_pass_through_output nw_framer_prepend_application_protocol
nw_framer_set_input_handler nw_framer_write_output nw_parameters_copy_default_protocol_stack
nw_parameters_create_secure_tcp nw_parameters_set_privacy_context nw_privacy_context_add_proxy
nw_privacy_context_create nw_protocol_copy_tls_definition
nw_protocol_stack_clear_application_protocols nw_protocol_stack_prepend_application_protocol
nw_proxy_config_add_match_domain nw_proxy_config_create_http_connect
nw_proxy_config_set_failover_allowed nw_release nw_tcp_options_set_no_delay
nw_tls_copy_sec_protocol_metadata nw_tls_copy_sec_protocol_options nw_tls_create_options pipe poll
proc_pidinfo read recv sec_identity_create sec_protocol_metadata_get_negotiated_protocol
sec_protocol_metadata_get_negotiated_tls_protocol_version
sec_protocol_options_add_tls_application_protocol sec_protocol_options_set_local_identity
sec_protocol_options_set_peer_authentication_required sec_protocol_options_set_tls_server_name
sec_protocol_options_set_verify_block sec_release sec_retain sec_trust_copy_ref send setsockopt
socket strcmp usleep write
```

Linked frameworks and runtime libraries from `otool -L out/client`

```text
out/client:
	/System/Library/Frameworks/Network.framework/Versions/A/Network (compatibility version 1.0.0, current version 6681.1.1)
	/System/Library/Frameworks/Security.framework/Versions/A/Security (compatibility version 1.0.0, current version 62460.1.2)
	/System/Library/Frameworks/CoreFoundation.framework/Versions/A/CoreFoundation (compatibility version 150.0.0, current version 5027.0.69)
	/System/Library/Frameworks/Foundation.framework/Versions/C/Foundation (compatibility version 300.0.0, current version 5027.0.69)
	/usr/lib/libSystem.B.dylib (compatibility version 1.0.0, current version 1359.0.0)
	/usr/lib/libobjc.A.dylib (compatibility version 1.0.0, current version 228.0.0)
```

## Coordinator runs outside the sandbox, 2026-12-29

Forwarding through an explicit CONNECT proxy works end to end (`./run.sh proxy`). Speed against macOS Apache with TLS 1.2, certificate checks off on both sides, 6 s per sample, raw rows in `apache-tls12-runs.txt`. Apache was the limit for req/s, so only CPU per request is a fair comparison.

| Connections | Samples | This client req/s | `oha` req/s | This client CPU | `oha` CPU |
|---:|---:|---:|---:|---:|---:|
| 1 | 4 | 10,400 | 11,600 | 38 µs | 14.6 µs |
| 50 | 4 | 39,200 | 46,900 | 31.9 µs | 18.7 µs |
| 500 | 1 | 62 | 50,900 | 16,322 µs | 14.3 µs |

At 500 connections nearly all time goes to connection set-up in Apple's code: `nw_association_register_internal` walks every flow that already exists to the same endpoint.
