# Task B14: NTLM sign-in

Worktree branch `feat/ntlm`, branch `feat/ntlm`. You are its only writer and you cannot commit.
Write in `pkg/request/auth/ntlm/` (new, `request.auth.ntlm`: messages and their mathematics, no network), the smallest possible hook where a send meets a `401` (`pkg/request/send/`), and rows at the end of `docs/differences.md` tagged B14.

Read first: `docs/survey/02-request-engine.md` row E11 and 2.4, `pkg/request/API.md`, `pkg/request/auth/basic/digest*.blood` and how `pkg/request/send/flow.blood` answers a digest challenge, `pkg/net/h1/README.md` (one connection kept for all three steps), `docs/survey/01-formats.md` line 48 (`auth:ntlm` has username, password, domain; the model has it already).
Reference, read only: MS-NLMP (the public specification; quote section numbers in tests), `$BRUNO/packages/bruno-requests/src/auth/ntlm.ts` with its spec, `packages/bruno-tests/src/ntlm`.

## What it is
A person sets NTLM with user, password and domain on a request, a folder or the collection. The app signs in to the server and shows the answer.

## Must
1. MD4 and HMAC-MD5 (check what `std.crypto` has first), NTLMv2 with the target info of the challenge, timestamp of the server when it sends one, MIC when it is asked for, session security flags as clients of today send them. NTLMv1 and LM are never sent: a server that wants only those is refused with a line that says so. `DOMAIN\user` and `user@domain` in the name field work when the domain field is empty.
2. The three steps go over **one** connection by HTTP/1.1, also when the settings say HTTP/2 or the connection was reused. The body of a POST goes out once the server can take it, never twice to a server that acted on it. A connection that closes in the middle is started again once from the first step.
3. Works for `401 WWW-Authenticate: NTLM` and `Negotiate` with NTLM inside. Behind a redirect to another site nothing of it goes along (the rule of `request.redirect`). Proxy sign-in with NTLM (407) is not part of this: say what is missing.
4. A challenge is not trusted: lengths and offsets that lie, 2 GB, target info without an end. No crash, no hang, a clear failure.
5. Name, password, hashes and the messages of the sign-in are hidden in the timeline, the log and in failures, like those of digest.
6. Runs in window, CLI, runner and load test, because all go through `request.send`. A load test does not sign in again for every request of a connection that is signed in.
7. Code snippets and `curl` import know `--ntlm` already or say what is missing.

## Tests
The vectors of MS-NLMP 4.2 byte for byte (injected time and random numbers). A server of our own on loopback that checks the proof and that all three steps came over one socket; wrong password; closed in the middle; challenge damaged at random (small sizes first). The Node server of the original (`packages/bruno-tests/src/ntlm`), if its modules are already on this Mac, is allowed for this test: install nothing, stop it by its process id. Made-up users only.

## Done when
`pkg/request/API.md` has a section, files under ~200 lines, `check --all-errors`, lint of your files, tests of `pkg/request/auth/ntlm`, `pkg/request/send` (without `slow`) pass. Never run the whole suite.
Report: API, hook in `send` with file and line, vectors that match, last lines of every command, what is not done.
