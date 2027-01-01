# Review: signing, proxies and their settings (B13, B16, U18)

Claude wrote all of it. Code: `pkg/request/auth/{sign,basic}/`, `pkg/net/proxy/`, the proxy part of `pkg/request/send/` and `pkg/net/pool/`, `apps/desktop/settings/` (proxy only). Rows B13, B16, U18 of `docs/progress.md`.

1. **AWS v4 and OAuth 1.0** against what the original sends (`$BRUNO/packages/bruno-requests/src/auth`, `bruno-electron/src/ipc/network`): encoded and empty query values, the same name twice, `+`, `%2F` and a dot segment in the path, a body that is a file, a form body, a header with spaces, a port in the host, a session token, S3 against other services, a clock that is wrong. OAuth 1.0: every signature method, the place of the parameters (header, query, body), `realm`, a body hash, an RSA key that is broken.
2. **Digest, WSSE, basic**: `qop` missing, `auth-int`, several challenges in one answer, `stale=true`, a nonce with quotes, a name with a colon or a letter beyond ASCII, a 401 after a 401 (no endless loop).
3. **Proxies**: a password never goes to the target, never into a log or an error text; a proxy that answers slowly, half, with 407, with 200 and then nothing; `CONNECT` with IPv6; SOCKS4a and SOCKS5 with a name that the proxy resolves; the bypass list (`*.example.com`, `.example.com`, a port, CIDR, `localhost`); a connection of one proxy is never used again for another proxy or another account.
4. **PAC**: a small script only (no loop, no waiting): the answer `PROXY a; SOCKS b; DIRECT` falls through in order, a script that raises.
5. **Settings**: text that is typed and not saved, a password that stays in the Keychain when the page is saved, a wrong port.

Servers only on `127.0.0.1` that the test opens itself. Made-up values only.
