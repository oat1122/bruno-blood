# Sending a request

`request.send.Sends` does a whole send: variables, secrets, sign-in, cookies, redirects, decoding, timeline. The window starts and cancels on its own thread, and reads the events on a worker. How a request is filled in is in `prepare/API.md`; the event and result types are in `pkg/model/contract/`.

## Service

```blood
pub shareable service request.send.Sends {
    fn send(move job: Job) -> model.contract.SendId
    fn next(id: model.contract.SendId) -> Option<model.contract.SendEvent>
    fn cancel(id: model.contract.SendId)
    fn timeline(id: model.contract.SendId) -> model.contract.Timeline
}
pub struct request.send.Job {
    request: model.Request
    context: request.prepare.Context        // collection, folders outer to inner, environment, root, transport options
    layers: Vec<model.contract.VarLayer>    // global and inherited environments, runtime, prompts, process
    workspace: str                          // the workspace folder, which keeps the secrets of a global environment
    secrets: Vec<(model.contract.SecretKey, model.Secret)>  // secrets the caller holds already
    send_cookies: bool                      // true
    store_cookies: bool                     // true
}
pub fn request.send.collect(request: model.Id, id: model.contract.SendId) -> model.contract.SendResult needs { Sends }
```

- `send` and `cancel` never wait, so the UI thread calls them.
- `next` waits on a worker until there is an event. It gives `None` after the last one. One reader per send. Read to the last event also after `cancel`, because that is when the send is forgotten.
- Every send has exactly one last event (`is_last()`): `Finished`, `Failed` or `Cancelled`. After `cancel` everything not read yet is dropped and the last event is `Cancelled`, within 50 ms.
- Order: `Started`; then per hop `Connected`, `TlsDone` for https, `RequestSent`; then `Headers` and `Body` pieces of the answer that is shown; then the last event. Answers that only lead on (a followed redirect, an answered Digest challenge) appear in the timeline alone.
- `Started.at` is a reading of `std.perf.now_ns()`. `Finished.timing` adds up the phases of all hops; `total` is measured from the start of the send to its end.
- `Body` pieces the reader has not taken yet are joined into one, so a slow reader gets fewer and larger ones. Nothing limits how much waits.
- `timeline` is complete before the last event is out and is given away once. Of sends nobody asks about the last 256 are kept. Every secret in it is replaced by `<hidden>`, also percent-encoded or escaped; `Authorization` keeps only its first word. Cookies stay visible.
- `collect` waits for the end and builds a `SendResult`, for callers that do not show progress, such as the runner.

## Waking the window without polling

`next` parks its thread on a channel that only this send rings; there is no timer. After each event the thread posts it to the window's queue and writes one byte to the non-blocking socket pair the window's event loop watches (`std.sys.Unix.pair_nonblocking`, `sh.fd(host.fd, .Ready)`). The kernel then wakes the window. `send/wiring_tests.blood` shows it with a `Poll.wait` in place of the window. Each running send keeps one reading thread, so fork a reader per running send, or as many as may run at once: a single one shared by all tabs would make the second tab wait for the first.

## Providing it

```blood
// main: made before `run`, freed after it.
let hub = request.send.Hub.new(8)          // sends that may run at the same moment
defer hub.release()

// run(hub: request.send.Hub), inside its `scope`. `hub` has to be a parameter: a layer cannot borrow a local.
let names = fork { request.send.resolve(hub) }                 // host names, one or two of these
let one = fork { sender(hub)? }                                // as many as Hub.new got
provide { request.send.Sends.Live(hub) } { try window(…) }
hub.stop()                                                     // cancels what still runs and lets the forks return
// join names and every sender

fn sender(hub: request.send.Hub) needs {
    mac.tls.System, std.sys.Poll, std.sys.Net, std.sys.Fs, std.sys.Random, std.sys.Clock, std.tasks.Tasks
    model.contract.Secrets, request.cookie.Cookies
} fails { std.sys.IoError } {
    let link = request.send.Link.new()
    defer link.release()
    provide { net.r#loop.Tcp, mac.tls.Tls(link.options, link.report) } { request.send.work(hub, link)? }
}
```

- `mac.tls.System` is the part of macOS that TLS uses. Provide it once around everything, inside `std.Unsafe`: `provide { …, std.Unsafe } { provide { mac.tls.System } { … } }`. The dependency on `mac` needs `allow_ffi: true`.
- The connection layers are not shareable, so each worker provides its own. Without `mac.tls.Tls` https ends with `Tls(Handshake)`.
- One `request.cookie.Cookies` and one `model.contract.Secrets` for the whole app, provided around `run`: `request.cookie.Cookies.Memory` keeps the cookies until the app ends. The secrets come from the Keychain layer of `mac`, in tests from `model.contract.Secrets.Fake`.
- `request.send.Exchanges(hub)` supplies `model.contract.Transport` from the same workers: one exchange of a prepared `WireRequest`, without cookies, redirects or a timeline.

## What decides what

- Time limit: `request.settings.timeout`, else `context.options.timeout_ms`; 0 is no limit. It counts for each exchange, with the name lookup.
- Secrets: a `Stored` name is asked for only when the request uses it, first in `job.secrets`, then in `model.contract.Secrets`, always by its whole key. That is `{ folder: context.root, environment: its name, name }` for a variable of an environment, `folder: job.workspace` for one of a global environment, and an empty `environment` for everything else, such as sign-ins and the passphrase of a certificate. A missing one ends the send with `MissingSecret` and its name.
- Client certificate: the first enabled one in `collection.config.certificates` whose domain fits the address of the hop. `*` stands for any text and a port may follow. One in `context.options` is offered to the first site only.
- TLS: `context.options` has `verify_tls`, `ca_path` (PEM, added to the authorities of this Mac, or used alone when `system_cas` is off) and a client certificate with its passphrase. The files are read again for every connection, and a changed one gets a new connection.
- `collection.config.proxy`: `Off` drops `context.options.proxy`; `Custom` is refused with B16.
- Refused with the number of their work item: proxy B16, HTTP/2 only B17, OAuth 2.0 B15, AWS and OAuth 1.0 B13, NTLM B14, gRPC B20, WebSocket B21.

## What TLS can say

`mac.tls.Tls` makes its connections with Network.framework: TLS 1.2 and 1.3, `http/1.1` by ALPN. A refused certificate always ends the send, and `Failure.detail` is a sentence for the person.

| `Failure.kind` | When |
|---|---|
| `Tls(Expired)` `Tls(NotYetValid)` `Tls(WrongHost)` `Tls(UnknownIssuer)` `Tls(Revoked)` | macOS did not accept the certificate of the server for this reason |
| `Tls(NeedsCertificate)` | the server wants a client certificate, or did not take the one it got |
| `Tls(Handshake)` | everything else: no common version or cipher, no TLS at all, or a rule of macOS such as at most 825 days of validity |
| `Timeout` in phase `Tls` | the server took the connection and never finished the handshake |
| `MissingFile` | a CA, certificate or key file is not there |
| `InvalidRequest` | such a file is there and cannot be used, with the reason: wrong passphrase, a kind of key macOS does not take, a key of another certificate |

A client certificate is PEM with its key (RSA, P-256, P-384 or P-521 as PKCS#1, SEC1 or PKCS#8, also locked with a passphrase) or one PKCS#12 file. Nothing goes through a keychain.

## Cookies

```blood
pub shareable service request.cookie.Cookies {
    fn header(url: str) -> str               // the `Cookie` value for a request to url, or empty
    fn keep(url: str, lines: Vec<str>)       // the `Set-Cookie` lines of an answer from url
    fn all() -> Vec<Cookie>
    fn put(cookie: Cookie)                   // also replaces the one with the same name, domain and path
    fn remove(cookie: Cookie)
    fn clear(domain: str)                    // all of them when empty
}
pub fn request.cookie.join(own: str, jar: str) -> str
```

`Secure` cookies go to https and to this Mac. A cookie for a public ending such as `co.uk` is refused by a short built-in list, not by the full public suffix list. `SameSite` is kept and shown but blocks nothing, because a client has no page a request could come from.

## Redirects

```blood
pub fn request.redirect.Trail.new(limit: u32, forward_auth: bool, move private_headers: Vec<str>) -> Trail
pub fn request.redirect.Trail.turn(t: Trail, request: WireRequest, head: ResponseHead) -> Turn   // Stay, Go(url), Refuse(TooMany | Circle | BadAddress)
pub fn request.redirect.Trail.follow(mut t: Trail, mut request: WireRequest, head: ResponseHead, to: str)
pub fn request.redirect.same_site(a: str, b: str) -> bool
```

301, 302 and 303 turn every method but HEAD into GET without a body; 307 and 308 repeat the request. Another scheme, host or port gets no `Authorization`, `Cookie`, `Host`, `x-amz-*`, common token headers or headers that hold a secret; `settings.forward_auth` keeps them except `Host`, `x-amz-*` and a sign-in from the address. An answer that is not followed, because of the limit, a circle or a broken `Location`, is the result, and the log says why.

API READY
