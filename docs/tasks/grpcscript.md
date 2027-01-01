# Task X15: scripts of gRPC requests

Branch `feat/grpc-script`, made from `main`. You are its only writer. 
Write in `pkg/script/api/grpc/` (new, `script.api.grpc`), `pkg/runner/grpc/` (new, `runner.grpc`: what surrounds a call), and small additions in `pkg/runner/pipeline/` where the four functions become known. Rows at the end of `docs/differences.md` tagged X15. The page (`apps/desktop/request/grpc/`, `apps/desktop/shell/grpc.blood`) only gets the hook that runs them.

Read first: `docs/survey/03-scripting-cli.md` 3.10 and row P16, `pkg/script/API.md`, `pkg/runner/API.md` (trust, what is hidden, variables, memory shared by scripts), `pkg/runner/pipeline/{facts,play,kit,passage,blind}.blood`, `pkg/request/grpc/API.md`, `pkg/net/grpc/call/README.md`.
Reference, read only, in `$BRUNO/packages/`: `bruno-js/src/grpc/`, `bruno-electron/src/ipc/network/grpc-script-orchestration.js` and their specs. Port every case that makes sense in Lua; list the others with the reason.

## Must
1. `before_call_start`, `before_message_send`, `after_message_receive`, `after_call_end` in the script file of the request, and of folder and collection in the order that HTTP uses. `bru.grpc.request` and `bru.grpc.response` as in the survey, as Lua: metadata can be changed only in `before_call_start`; `bru.run_request` or whatever its name here says that it is not for gRPC.
2. What breaks: `before_call_start` stops the call; `before_message_send` stops that message (`Message N: ...`) and not the call; `after_message_receive` is told and the call goes on; `after_call_end` runs once, whatever the end was (also when the person cancels).
3. Scripts run in the order of the messages, on a worker, never on the thread of the window. A stream of 100,000 messages with an empty `after_message_receive` stays within 25 µs of script per message, memory stays bounded, and a stop answers within 50 ms. A state that lives for the whole call is allowed (one VM per call and level) if the API says so and the memory shared by scripts counts it; say what you chose and why. Without a script there is no cost at all.
4. Trust and secrets exactly as for HTTP: without trust scripts see messages and metadata with the secrets hidden, may not add a secret, and may not move the call to another host.
5. Results of tests, printed lines and changed variables come out through the shapes that the window has for HTTP (`Review`).

## Done when
`check --all-errors`, lint of your files, your tests and those of `pkg/runner/pipeline` pass, a real server written in the test (h2 over a socket, look at `pkg/request/grpc/*_tests.blood`), numbers in release with `tools/queue.sh alone`, `pkg/script/API.md` and `pkg/runner/API.md` say how it is used. Files under ~200 lines, one job each. Never run the whole suite.
Report: API with signatures, numbers, cases left out, last lines of every command, what the page has to do.
