## S6 review — `87c4512`

| Claim | Verdict | Evidence |
|---|---|---|
| 1. App, links and menu | **PARTLY** | Blood binary built. `make-app.sh:20` returned `Invalid Iconset.` Menu callback passed. Signing, shortcut, Finder launch and cold/warm links remain unverified. No handler registered. |
| 2. Crypto | **FALSE** | Both RSA formats matched all eight OpenSSL values. Empty input, 100 MiB, invalid IV lengths, wrong key, padding and malformed PEM passed. Two counterexamples below. |
| 3. Keychain | **PARTLY** | Thai and embedded-NUL missing lookups passed. Simulated denial preserved `-25308`. Actual `SecItemAdd` returned `100001` (Operation not permitted). Replacement, deletion and 1 MiB storage blocked. **Items created: none.** |
| 4. Trash | **PARTLY** | Permission failure returned Cocoa 513, exit 1. Original file remained intact. Successful movement and restoration blocked. |
| 5. System proxy and PAC | **NOT CHECKABLE** | Localhost returned `kCFProxyTypeNone`. PAC execution requires JavaScript, prohibited by the review rules. Existing tests cover only two of the four claimed dropped types. |
| 6. File limit | **TRUE** | With the child process starting at 256, exact output was `open files: 256 -> 10240`. |

## Verdict — MUST FIX

- **`crypto/rsa.blood:28–31`** — A valid X.509 certificate supplied as PEM crashes with `SIGBUS`. Expected a recoverable error. Failing test `crypto/rsa_tests.blood:15`.
- **`crypto/common.blood:60`** — Encrypt sixteen `0x10` bytes, remove the final ciphertext block, then decrypt. Returns successful empty plaintext instead of an error. Failing test `crypto/boundary_tests.blood:57`.

The real `pkg/mac` module must validate imported RSA object types before signing and require authenticated encryption or integrity verification wherever truncation detection is required. CBC padding alone cannot guarantee it. Preserve native error codes. The FFI inventory is in `spikes/macos/package.blood`, covering AppKit, CFNetwork, Foundation, Security and libSystem.

Three test files added. No production edits or commits.

### Exact final output

`tools/blood.sh test spikes/macos/crypto/{common,boundary,rsa}_tests.blood spikes/macos/system/{keychain,limits}_tests.blood spikes/macos/app/events_tests.blood`

```text
query-v2 test scope=reaching
spike_macos.crypto.a PEM certificate is not a signing key (depth 0, Direct) native
  crash cases=1: signal 10: blood crash: SIGBUS (signal 10) addr=0x357d94923203a64d
backtrace:
  #0 0x357d94923203a64d
  #1 0x18c7b7828
  #2 0x18c7b4e28
  #3 0x10274fe3c
  #4 spike_macos_spike_macos.crypto.a_PEM_certificate_is_not_a_signin (0x102630644)
  #5 0x102738d68
  #6 0x102739164
  #7 0x18884be7c

  rerun: blood test 'spike_macos.crypto.a PEM certificate is not a signing key' --engine native
spike_macos.crypto.reject a missing final ciphertext block (depth 0, Direct) native
  fail cases=1: blood failure: assert failed in spike_macos:spike_macos.crypto.reject a missing final ciphertext block (spikes/macos/crypto/boundary_tests.blood:57)
"success with 0 bytes" != "error"

  rerun: blood test 'spike_macos.crypto.reject a missing final ciphertext block' --engine native
spike_macos.system.Thai account, embedded NUL, empty and 1 MiB secrets (depth 0, Direct) native
  fail cases=1: s6r.218100e3455bab19a89cd49f0a7121f1
MacError { step: SecItemAdd, code: 100001 }
blood failure: test spike_macos.system.Thai account, embedded NUL, empty and 1 MiB secrets returned error spike_macos.native.MacError (tag 1), propagated by '?' or 'fail'

  rerun: blood test 'spike_macos.system.Thai account, embedded NUL, empty and 1 MiB secrets' --engine native
listed=0 picked=12 executed=12 passed=9 failed=3 skipped=0 refused=0
```

```text
ok: check
ok: 0 lint findings
```