# gRPC client

Use `request.grpc` for a gRPC request of a collection. Dispatch that job here instead of sending it to `request.send.Sends`. A call owns a worker until its final event.

## Main

1. Create one `hub = request.grpc.Hub.new(count)` and set `hub.home` to the home folder, which only profiles of AWS need. Fork `request.grpc.resolve(hub)` under the application's DNS provider. Fork `count` workers alongside it. Extra calls wait in order for a worker.
2. Provide the same clock, filesystem, networking, poller, randomness and secrets as HTTP. There are no cookies: gRPC has none. Inside the macOS system provider, run the following once **per worker**.

```blood
let link = request.send.Link.new()
defer link.release()
provide { net.r#loop.Tcp, mac.tls.Tls(link.options, link.report), mac.tls.Keys } {
    request.grpc.work(hub, link)?
}
```

3. Provide `request.grpc.Calls.Live(hub)` to the window, scripts and event readers. Give the layer a view of the hub. Keep the window thread out of `next`, `learned` and `services`, and out of `say` with large messages, which are turned into bytes before it returns.
4. Call `hub.stop()`, join workers, resolver and readers, then consume the hub with `hub.release()`.

```blood
Hub.new(count: u64) -> Hub
Hub.stop(hub: Hub)
Hub.release(move hub: Hub)
resolve(hub: Hub) needs { std.sys.Dns }
work(hub: Hub, link: request.send.Link) fails { std.sys.IoError }

Calls.open(move job: request.send.Job, move schema: Shared<net.grpc.schema.Book>) -> model.contract.SendId
Calls.say(id: model.contract.SendId, move json: str) -> Result<(), Refusal>
Calls.finish(id: model.contract.SendId) -> bool
Calls.next(id: model.contract.SendId) -> Option<Event>
Calls.cancel(id: model.contract.SendId)
Calls.is_over(id: model.contract.SendId) -> bool
Calls.learn(move job: request.send.Job) -> model.contract.SendId
Calls.learned(id: model.contract.SendId) -> Result<net.grpc.schema.Book, model.contract.Failure>
Event.is_last(e: Event) -> bool

services(move job: request.send.Job) -> net.grpc.schema.Book needs { Calls } fails { model.contract.Failure }
schema_of(job: request.send.Job) -> net.grpc.schema.Book needs { model.contract.Files } fails { model.contract.Failure }
from_files(root: str, paths: [str], folders: [str]) -> net.grpc.schema.Book needs { model.contract.Files } fails { model.contract.Failure }
grpcurl(job: request.send.Job, method: str, messages: [str]) -> str
fill(message: model.Message, mut scope: request.vars.Scope) -> str
```

## The schema

- `schema_of(job)` reads the `.proto` file that the request names, with the import folders and files of the settings of the collection. When `job.request.grpc.proto_path` is empty, ask the server with `services(job)`. Put the book into `Shared.new(…)` once, keep it, and give each call `schema.share()`.
- `from_files` looks for an import in the folder of the first file, then in `folders`, then beside the file that wants it. Nothing outside of the root, those folders and the named files is read. A missing import says which file and line wants it and every place that was searched.
- `services` speaks reflection v1 and, when the server does not know that, v1alpha, with the metadata and the sign-in of the request. It takes at most 8 MiB in all, and 30 seconds unless the request has a limit. To be able to stop it, use `learn`, `learned` on a worker, and `cancel`.
- `book.services[i].methods[j]` has `path`, `input`, `output`, `client_streaming`, `server_streaming` and `comment`. `net.grpc.schema.example(book, method.input)` makes the first message.

## One call

- `open` never waits. The method is `job.request.grpc.method`. Its kind is what the schema says, not what the file says.
- A call that sends one message (unary, server stream) sends the message that is `selected`, else the first, else `{}`. It is judged before anything goes out. `say` and `finish` answer `Closed` and `false` for it.
- A call that sends many sends nothing by itself. `say` takes finished JSON: fill the variables of a saved message in with `worded` first. Messages may be said before the call is open and keep their order. `Refusal.Invalid(words)` names the field that does not fit. The limits are 64 MiB per message, 64 MiB and 65,536 messages that are not read as `Said` yet.
- One reader per ID calls `next` until the last event, which is `Ended`, `Failed` or `Cancelled`. A later call returns `None`. Drain even if the window hides the call.

| Event | Meaning |
|---|---|
| `Started { at }` | a worker took it |
| `Aimed { address, left_out, metadata }` | the address with its method, variables filled in, secrets hidden · names of inherited metadata that gRPC sets itself and that stayed behind · veiled metadata sent on the wire |
| `Connected { remote, reused }` `TlsDone { version, protocol }` | a connection, perhaps one of an earlier call |
| `Answered { status, metadata }` | the headers of the answer. An answer of headers only has none |
| `Batch(items)` | `Said` once written, `Heard` as JSON with its bytes on the wire, `Unread` for bytes that do not fit the schema |
| `Ended(Ending)` | code, name, message, details as JSON, trailers. `said` is false when no server gave a status: then `message` says what happened, and `http` and `page` hold what a proxy answered |
| `Failed(Failure)` | nothing was called, or there was no connection |

- Everything except the messages goes through the veil. Messages contain their actual text and can contain secrets.
- When 1 MiB or 4,096 items lie unread, no more is taken and the server has to wait.
- A cancel ends the call on both sides at once. The connection stays for the next call to the same place, for 30 seconds.

## What goes out

- Without a scheme `localhost`, `*.localhost`, `127.0.0.1` and `[::1]` are called without TLS, all others with it. `grpc` and `http`, `grpcs` and `https` are the same. The path of the address goes in front of the method. `unix:/path`, `unix:///path` and `unix:relative` dial a local Unix domain socket without TLS or proxy (for calls, streaming and reflection). `unix-abstract:` is rejected because macOS has no abstract Unix socket namespace.
- No deadline is set unless the request has a time limit of its own. The limit of the app counts for calls that are answered once, not for streams. A connection may take 30 seconds.
- Metadata whose name ends in `-bin` is Base64 in the file. Names that belong to gRPC or HTTP/2 are refused in the request itself and left out when a folder or the collection brings them.
- Sign-ins: basic, bearer, API key as metadata or in the address, WSSE, OAuth 2.0 with a token that was fetched before, AWS Signature v4 and OAuth 1. AWS signs the only message; a stream of ours needs the metadata `x-amz-content-sha256: UNSIGNED-PAYLOAD`. OAuth 1 signs in the header or the address, not in the body. Digest, NTLM and EdgeGrid are refused with a reason. A sign-in with a gap never goes out.
- For OAuth 2.0 run the sign-in over HTTP first. `token_key` tells where its token has to be.

## For the parts that only know HTTP

```blood
plain(job: request.send.Job) -> request.send.Job
worded(job: request.send.Job, message: model.Message) -> (str, Vec<str>)
token_key(job: request.send.Job) -> Option<model.contract.SecretKey>
```

- `plain` gives a POST with the messages as its body. Ask it for `inputs()`, `prompts` and the names of secrets, never send it.
- `worded` fills a message in and names the secrets that nobody has. Do not send a message that lacks one.

## Numbers

Release on this Mac, 2026-12-30, against the test server in the same process ([speed_tests.blood](speed_tests.blood)):

| What | Result |
|---|---|
| First call of a new hub, from `open` to its last event | 1.2 ms |
| 1,000 later calls | median 45 µs, 99 of 100 below 153 µs, at most 221 µs |
| Server stream of 100,000 small messages, read as JSON | 27 ms |
| 8 idle streams for 5 seconds | 10 ms of processor time, 1.4 MiB of memory, both with the test server, which wakes up 50 times a second. A worker sleeps without a limit |
