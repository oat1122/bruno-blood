# Review: NTLM sign-in over HTTP/1.1 (B14)
Review at the head of `main`. The author is another vendor's model. The change is `git show 4582b07`.
Contracts: `pkg/request/API.md` (NTLM), `docs/differences.md` (rows B14), the task in `docs/tasks/done/ntlm.md`. The original: `$BRUNO/packages/bruno-electron` and `bruno-requests` (read only) and its `axios-ntlm`.

1. "Done when" of the task, row by row.
2. Bytes. The author checked against nobody. Compute from Microsoft's MS-NLMP section 4.2 (public worked examples for NTLMv2: NTOWFv2, NTProofStr, session base key, LMv2, key exchange) with Python `hashlib`/`hmac` written by you, independent of this code: hashes, `NTLMSSP_AUTH` layout, MIC over the three messages, target info with and without a timestamp, names in Thai and beyond the BMP, domain given as `DOMAIN\user`, `user@domain`, an own field, empty domain. MD4 is missing from some Python builds: then write it in Python from RFC 1320.
3. The connection. NTLM signs in a connection and not a request: the challenge answered on another connection, a server that closes after the 401, a pooled connection that a different account signed in, two requests at once with different accounts, a redirect to another host in the middle, a 401 with a huge or endless body, `Negotiate` that offers only Kerberos, challenge messages cut at every byte, offsets and lengths beyond the message, a second 401 after the third message, cancel and time limit at every step. Nothing of one account may ever go out on a connection of another, and no password-derived bytes to another host than the one asked for.
4. What is written: timeline, history, curl, errors. The password and everything that allows guessing it offline (NTProofStr with the challenge) belongs in none of them in the clear.
5. The GET before a request with a body: what does a server see that counts requests; is a POST ever sent twice.
6. Performance: the time of one sign-in without the network, and that requests without NTLM allocate nothing more than before.
Only servers on this computer that you start and stop yourself, and only made-up accounts. Never the real Keychain, never a real account.
You are not to change the code under review, only `_tests.blood` files. Report as in the rules: the table, new defects with tests, measurements, then what is fine.

Run only the tests of the parts you look at (`tools/blood.sh test <path>`), never the whole workspace, one command at a time, heavy measurements only through `tools/queue.sh alone`. Others share the compile queue: set `QUEUE_WAIT=1800`. Leave your `_tests.blood` files in the worktree, no commit, change no other file; bring pictures back with `git checkout -- docs/design/screens`.
