# Wire byte differences (Bruno `820a6da8d` vs `bruno-blood`)

This file lists what is allowed to differ when `compat/wire` compares the HTTP/1.1 bytes sent by `bruno-blood` against goldens recorded from the original Bruno CLI (`820a6da8d`).

Anything **not** listed here is treated as an unexplained failure (`DIFF`) and fails the test suite.

## 1. Wire normalizations (still counted as `equal`)

These reflect transport/runtime mechanics that do not change HTTP semantics:

| What | Bruno (`820a6da8d`) | `bruno-blood` | Reason |
|---|---|---|---|
| Loopback port in `Host` | `127.0.0.1:<port>`, `localhost:<other-port>` | Ephemeral loopback ports | Both test servers bind local ports; normalized to `<port>` and `<other-port>`. |
| Auto-generated multipart `boundary` | `--------------------------` + 24 random decimal digits (`form-data`) | `--------------------------` + 24 random hex digits (`request.prepare.multipart`) | Random boundary token generated per send when no explicit `boundary=` is set in `Content-Type`. Custom boundaries are compared byte-for-byte. Raw `Content-Length` is checked against each side's own raw body length before boundary normalization. |
| Relative order of automatic/transport headers | Axios + Node order (`Accept`, `Content-Type`, `User-Agent`, `Content-Length`, `Accept-Encoding`, `Host`, `Connection`) | `request.prepare.headers` + `net.h1` order (`Accept`, `Content-Type`, `User-Agent`, user headers, `Accept-Encoding`, `Connection`, `Host`, `Content-Length`) | Header ordering between axios/Node auto-headers and `net.h1` framing headers is an artifact of Axios and Node's `http.ClientRequest`. User-supplied headers are still compared in **exact order, casing, and value**. |
| Default `User-Agent` version | `bruno-runtime/<cli-version>` (currently `1.16.0`) | `bruno-runtime/1.16.0` | Currently identical; if a Bruno version bump changes only the `bruno-runtime/<ver>` default, explicit user `User-Agent` headers are still compared byte-for-byte. |
| Default `Connection` header | Added by Node's keep-alive agent (`Connection: keep-alive`) | Added by `request.prepare.headers` (`Connection: keep-alive`) | Transport hop-by-hop framing header; explicit `Connection` headers (such as `Connection: close`) are still compared byte-for-byte. |

## 2. Intentional per-case differences (counted as `differs on purpose`)

These match documented decisions in `docs/differences.md` or known CLI-vs-App discrepancies in `docs/survey/02-request-engine.md` §3.9. Each `ALLOW` line below is read by the Blood comparison test (`compat/wire/compare.blood`):

- **B3 (`02-url/query-table-amp-var`)**: When a `.bru` file has a `params:query` row whose value expands to text containing `&` (`1&b=2`) with `encodeUrl: true`, `bruno-blood` encodes `&` as `%26` so one row stays one parameter (`docs/differences.md`, B3). Bruno CLI ignores `params:query` and interpolates `url` directly, splitting `1&b=2` into two parameters.
- **B9 (`02-url/query-trailing-question-on`, `02-url/query-trailing-question-off`)**: `bruno-blood` preserves a trailing `?` in the request target (`docs/differences.md`, B9), whereas Axios/Node `new URL(...)` drops an empty query `?`.
- **U22 (`06-vars/inner/header-case-override`)**: When collection, folder, and request define the same header name in different letter case (`X-Case-Inherit` vs `x-case-inherit`), `bruno-blood` merges case-insensitively so the request header wins (`docs/differences.md`, U22). Bruno CLI's `mergeHeaders` uses a case-sensitive `Map`, allowing the inner folder's `x-case-inherit` to appear after and override `X-Case-Inherit`.
- **B1 & B4 (`04-body/json-typed-and-escape`)**: `bruno-blood` preserves full-precision integers >= 16 digits (`9007199254740993`, `docs/differences.md` B4) instead of JavaScript float rounding (`9007199254740992`), and escapes quotes inside JSON string templates (`docs/differences.md` B1).
- **Q21 / B8 (`07-redirects/r302-cross-host-default-q21`)**: When `forwardAuthorizationHeader` is omitted in `.bru`, `bruno-blood` defaults to `false` and strips `Authorization` on cross-host redirects for safety (`docs/differences.md`, B8). Bruno CLI defaults to `true` and forwards `Authorization`.
- **Bruno CLI §3.9 (`06-vars/inner/precedence-inner`)**: In `bruno-electron` (Desktop App) and `bruno-blood`, a folder with `auth { mode: none }` stops auth inheritance from outer folders. Bruno CLI's `mergeAuth` (`packages/bruno-cli/src/utils/collection.js:565`) ignores `mode === 'none'`, leaking the outer folder's `Authorization` header.
- **Command line only (`04-body/json-empty`)**: The desktop app sends `application/json` with an empty JSON body (`bruno-electron/src/ipc/network/prepare-request.js:429`), and so do we. The CLI sets no type there, and axios fills in `application/x-www-form-urlencoded`.
- **Command line only (`05-auth/apikey-query-literal`, `-existing`, `-space-bare`)**: The CLI puts the API key into the address before it fills in variables and encodes, so `{{env_key}}` goes out as `%257B%257Benv_key%257D%257D` and a space as `%2Bb`. The desktop app encodes first and adds the finished key last (`bruno-electron/src/ipc/network/index.js:395`, `:696`), and so do we.

```text
ALLOW 02-url/query-table-amp-var | hop 0 request-line
ALLOW 02-url/query-trailing-question-on | hop 0 request-line
ALLOW 02-url/query-trailing-question-off | hop 0 request-line
ALLOW 04-body/json-empty | hop 0 auto-header content-type
ALLOW 04-body/json-typed-and-escape | hop 0 auto-header content-length
ALLOW 04-body/json-typed-and-escape | hop 0 body
ALLOW 05-auth/apikey-query-existing | hop 0 request-line
ALLOW 05-auth/apikey-query-literal | hop 0 request-line
ALLOW 05-auth/apikey-query-space-bare | hop 0 request-line
ALLOW 06-vars/inner/header-case-override | hop 0 user-headers
ALLOW 06-vars/inner/precedence-inner | hop 0 user-headers
ALLOW 07-redirects/r302-cross-host-default-q21 | hop 1 user-headers
```
