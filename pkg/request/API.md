# Sending a request

`request.send.Sends` does a whole send: variables, secrets, sign-in, cookies, redirects, decoding, timeline. The window starts and cancels on its own thread, and reads the events on a worker. How a request is filled in is in `prepare/API.md`; the event and result types are in `pkg/model/contract/`.

## Service

```blood
pub shareable service request.send.Sends {
    fn begin_keys() -> Option<RunKeys>
    fn end_keys(handle: RunKeys)
    fn lookup(key: model.contract.SecretKey, handle: Option<RunKeys>, reply: std.sync.Channel<Result<model.Secret, model.contract.Failure>>)
    fn take_reply(id: model.contract.SendId, mut result: model.contract.SendResult) -> Option<Veil>
    fn send(move job: Job) -> model.contract.SendId
    fn next(id: model.contract.SendId) -> Option<model.contract.SendEvent>
    fn ready(id: model.contract.SendId, ns: u64) -> bool
    fn cancel(id: model.contract.SendId)
    fn answer(id: model.contract.SendId, address: str)      // where the browser ended, after `SignIn`
    fn timeline(id: model.contract.SendId) -> model.contract.Timeline
}
pub struct request.send.Job {
    request: model.Request
    context: request.prepare.Context        // collection, folders outer to inner, environment, root, transport options
    layers: Vec<model.contract.VarLayer>    // global and inherited environments, runtime, prompts, process
    workspace: str                          // the workspace folder, which keeps the secrets of a global environment
    secrets: Vec<(model.contract.SecretKey, model.Secret)>  // secrets the caller holds already
    private_values: Vec<model.Secret> = []  // captured values to hide when reused
    snapshot: Option<request.cookie.Snapshot> = .None
    run_keys: Option<request.send.RunKeys> = .None
    sealed: bool                            // false; true: what `secrets` lacks is missing, nothing is read from the store later
    send_cookies: bool                      // true
    store_cookies: bool                     // true
    most_sent: u64                          // no limit; a longer body, files included, is refused
    attended: bool                          // false; somebody is there who can sign in with a browser
    aim: request.send.Aim                   // Send
}
pub enum request.send.Aim { Send, SignIn, SignOut }
pub struct request.send.Inputs { host: str, uses: Vec<request.vars.Use>, lacking: Vec<model.contract.SecretKey>, invalid: bool }
pub fn request.send.Job.inputs(job: Job) -> Inputs
pub fn request.send.references(secret: model.Secret) -> Vec<str>
pub fn request.send.Veil.response(v: Veil, mut result: model.contract.SendResult, stop: std.sync.Atomic<bool>)
pub fn request.send.Veil.with_base64(v: Veil) -> Veil
pub fn request.send.Veil.with_mark(v: Veil, mark: str) -> Veil
pub fn request.send.Veil.join(mut v: Veil, other: Veil, cookies: bool)  // also hides what `other` does, with its cookies or without
pub fn request.send.Veil.hide_cookie(mut v: Veil, value: str)          // unless the value can be an ordinary word or number
pub const request.send.SHOWN: u64                                      // how much of a body the timeline keeps
pub fn request.send.Veil.finds(v: Veil, text: str) -> bool             // a secret is in there; a cookie does not count
pub fn request.send.Veil.screened(v: Veil, a: model.contract.Response, stop: std.sync.Atomic<bool>) -> Option<model.contract.Response>
pub fn request.send.levels(job: Job) -> Vec<model.contract.VarLayer>   // every level, the weakest first
pub const request.send.UNSAVED: str                                    // see "OAuth 2.0"
pub fn request.vars.is_long(text: str) -> bool                         // 8 characters or more: what nobody marked as secret is hidden from here on
pub fn request.send.collect(request: model.Id, id: model.contract.SendId) -> model.contract.SendResult needs { Sends }
pub fn request.send.collect_while(request: model.Id, id: model.contract.SendId, going: || -> bool) -> model.contract.SendResult needs { Sends }  // cancels when `going` says no
```

- `inputs` prepares without I/O. `Inputs` gives the destination host, variable uses, missing keys (`lacking`) and an `invalid` flag. Keep the host private. `references` returns just the variable names inside a secret template.
- The runner uses a separate `lookup` channel per key, shares the result with its readers and passes successful values in `Job.secrets`. Closing the channel cancels the wait. A worker skips a queued lookup whose channel has closed.
- With enabled certificates, pass the opaque `RunKeys` handle from `begin_keys` to `lookup` and every job. A redirect can select a certificate for the first time. The workers share those reads with the runner until `end_keys`.
- `send` and `cancel` never wait, so the UI thread calls them.
- `next` waits on a worker until there is an event. It gives `None` after the last one. One reader per send. Read to the last event also after `cancel`, because that is when the send is forgotten.
- `ready(id, ns)` waits for the next event for at most that long and says whether `next` would give one now. A layer that has no such thing says true.
- Every send has exactly one last event (`is_last()`): `Finished`, `Failed` or `Cancelled`. After `cancel` everything not read yet is dropped and the last event is `Cancelled`, within 50 ms, unless the send had ended before: then its own last event stays.
- Order: `Started`; then per hop `Connected`, `TlsDone` for https, `RequestSent`; then `Headers` and `Body` pieces of the answer that is shown; then the last event. Answers that only lead on (a followed redirect, an answered Digest challenge) appear in the timeline alone.
- `Started.at` is a reading of `std.perf.now_ns()`. `Finished.timing` adds up the phases of all hops; `total` is measured from the start of the send to its end.
- `Body` pieces the reader has not taken yet are joined into one, so a slow reader gets fewer and larger ones. A joined piece has at most 1 MB, and nothing limits how many wait.
- A coded body (`gzip`, `deflate`, `br`, `zstd`, also several on top of each other) is unpacked in steps of well under a millisecond, so `cancel` and the time limit hold in the middle of it. A body of more than 512 MB, coded or not, ends the send with `TooLarge`.
- Of an answer that only leads on, at most 1 MB of the body is kept for the timeline. `Exchange.body_size` says how large it was.
- A cancel does not wait for the Keychain, nor for a locked client certificate to be opened. That work ends on its worker and is thrown away: nothing is sent, no cookie is kept, and the worker takes its next send only after that. The timeline has the exchanges that were over by then.
- `timeline` is complete before the last event is out and is given away once. Of sends nobody asks about the last 256 are kept. See "What is hidden".
- `collect` waits for the end and builds a `SendResult`, for callers that do not show progress, such as the runner.
- A send beyond the workers of the hub waits for a free one. `cancel` ends it at once, and it never reaches the server.
- Sends and workers that wait take no processor time: `cancel` and `Hub.stop` wake the worker they mean.

## Waking the window without polling

`next` parks its thread on a channel that only this send rings; there is no timer. After each event the thread posts it to the window's queue and writes one byte to the non-blocking socket pair the window's event loop watches (`std.sys.Unix.pair_nonblocking`, `sh.fd(host.fd, .Ready)`). The kernel then wakes the window. `send/wiring_tests.blood` shows it with a `Poll.wait` in place of the window. Each running send keeps one reading thread, so fork a reader per running send, or as many as may run at once: a single one shared by all tabs would make the second tab wait for the first.

## Providing it

```blood
// main: made before `run`, freed after it.
let hub = request.send.Hub.with_lines(8)   // sends that may run at the same moment, over HTTP/2 too
defer hub.release()

// run(hub: request.send.Hub), inside its `scope`. `hub` has to be a parameter: a layer cannot borrow a local.
let names = fork { request.send.resolve(hub) }                 // host names, one or two of these
let one = fork { sender(hub)? }                                // one more than with_lines got: it carries HTTP/2
provide { request.send.Sends.Live(hub) } { try window(…) }
hub.stop()                                                     // cancels what still runs and lets the forks return
// join names and every sender

fn sender(hub: request.send.Hub) needs {
    mac.tls.System, std.sys.Poll, std.sys.Net, std.sys.Fs, std.sys.Random, std.sys.Clock, std.tasks.Tasks
    model.contract.Secrets, request.cookie.Cookies
} fails { std.sys.IoError } {
    let link = request.send.Link.new()
    defer link.release()
    provide { net.r#loop.Tcp, mac.tls.Tls(link.options, link.report), mac.tls.Keys } { request.send.work(hub, link)? }
}
```

- `mac.tls.System` is the part of macOS that TLS uses. Provide it once around everything, inside `std.Unsafe`: `provide { …, std.Unsafe } { provide { mac.tls.System } { … } }`. The dependency on `mac` needs `allow_ffi: true`.
- The connection layers are not shareable, so each worker provides its own. Without `mac.tls.Tls` https ends with `Tls(Handshake)`.
- One `request.cookie.Cookies` and one `model.contract.Secrets` for the whole app, provided around `run`: `request.cookie.Cookies.Memory` keeps the cookies until the app ends. The secrets come from the Keychain layer of `mac`, in tests from `model.contract.Secrets.Fake`.
- `request.send.Exchanges(hub)` supplies `model.contract.Transport` from the same workers: one exchange of a prepared `WireRequest`, without cookies, redirects or a timeline.

## What is hidden

The timeline and the detail of a failure show `<hidden>` in these places. Ordinary sends give the caller the original answer (`Headers`, `Body`).

- Every secret this send knows, wherever it stands: `scope.secrets`, secret variables, sign-ins that are marked secret, and what they became once their own placeholders were filled in (`scope.filled`). Of the variables of level `Process` that the request does not name, only values of 8 characters and more count, because `SHLVL=1` would hide every 1.
- What a sign-in wrote, marked secret or not, by its place: the header of an API key whatever its name, the parameter of an API key in the query, `X-WSSE`, and `Authorization` after its first word. The same text elsewhere is hidden from 8 characters on, because a shorter one is also part of ordinary words and numbers.
- A sign-in written into the address. It is sent as `Authorization` only when the request has none of its own.

A secret is found as it is, percent-encoded up to three times (also with `+` for a space), in every escape of JSON (`\/`, `\n`, `\u0041`, pairs of `\u` beyond the first 65536 characters), and in both on top of each other. Each of its characters may be written in another way. One that was typed encoded is also found decoded, with a `+` in it as it is and as a space, from 8 characters on. So is one that is Base64 of a text. Of a secret object the part that `{{object.key}}` filled in is hidden from 8 characters on. Not found is a secret that a server turned into HTML entities, base64 or hex. Only the base64 of a sign-in that this app wrote itself is known, with and without the `=` at its end.

A `Veil` finds base64 as well, because what passes through one goes to disk, into a report or to a script: in both alphabets, and from three bytes on also inside of a longer text. A line may break anywhere in it. The letters at its ends stay, because they belong to what stands beside it, too. Of a secret of more than 96 bytes the beginning is compared, and as many letters are hidden as it has.

A body in another alphabet, as its content type, a byte order mark or the `<meta>` of a page says, is looked through the way its reader decodes it. When something was hidden in it, it is UTF-8 from then on, with the mark of UTF-8 at its start, which counts more than the content type. `Veil.bytes` takes the content type as its second argument. In wide letters that nothing announces only a secret of ASCII is found.

Where a text is cut, because the timeline shows only the start of it or because the connection broke, everything goes that could be the beginning of a secret.

For ordinary sends, cookies that servers set stay visible in the window. What goes to disk passes through `Keepsake.covered` first, which hides cookies, too: in `Cookie` and `Set-Cookie` always, elsewhere from 8 characters on, and from 6 on when it is letters mixed with digits. A shorter one, a word or a number stays, because `lang=th` or `page=10` would take ordinary words and numbers of every answer with it. For a runner job with a snapshot, `next` and `collect` deliver timing, wire size, the masked timeline and the terminal outcome. The real response stays private. After `collect`, the runner must call `take_reply` once, including for a cancelled attempt. This moves the real response into the result for checks and captures, and returns a veil when redaction is needed. Before publishing, the runner uses `Veil.response` on the result and `Veil.text` on assertion, test and problem text. Discarded attempts release the private response without publishing it. OAuth 2 token exchanges do not use the jar.

A program that may not learn the secrets, such as a script of a collection that nobody trusted, gets `veil.with_base64().screened(answer, stop)`: the answer with `<hidden>` in its body, headers, status, address and trailers, also where a secret stands in Base64 or in another alphabet. `None` says that there was nothing to hide. JSON stays JSON: a number or a word in which something was hidden becomes a text, and quotes, commas and the letters of an escape stay, also when a secret consists of one. The person still sees the original answer. Cookies are hidden as in what goes to disk, in the window and in a run alike. For the scripts of a collection `runner.pipeline.after` does all of this.

## What decides what

- Time limit: `request.settings.timeout`, else `context.options.timeout_ms`; 0 is no limit. It counts for each exchange, with the name lookup. With `Job.attended` a 2xx answer whose first `Content-Type` is `text/event-stream` only has to bring its head in that time and then goes on until the server or `cancel` ends it; without somebody who watches the limit holds for the whole answer.
- Secrets: a `Stored` name is asked for only when the request uses it, first in `job.secrets`, then in `model.contract.Secrets`, always by its whole key. That is `{ folder: context.root, environment: its name, name }` for a variable of an environment, `folder: job.workspace` for one of a global environment, and an empty `environment` for everything else, such as sign-ins and the passphrase of a certificate. A missing one ends the send with `MissingSecret` and its name. With `job.sealed` only the passphrase of a certificate that a redirect selects is still read from the store.
- Digest: of all challenges in the `WWW-Authenticate` lines of a 401 the strongest one this app can answer is taken (`request.auth.basic.select_digest`), and the request goes out once more with it. Only the site where the send started gets one, unless `settings.forward_auth` is set.
- AWS Signature V4 and OAuth 1.0 (`request.auth.sign`) sign every exchange anew, over the headers and cookies it goes out with. Redirects go by the address before it was signed. Another site gets no signature for AWS, and one of OAuth 1.0 only with `settings.forward_auth`. A body from a file is read once for its hash and once more to send it. Set `hub.home` to the home folder, or no AWS profile is found. The RSA methods of OAuth 1.0 sign through `model.contract.Keys` (`mac.tls.Keys` in the app); a key file stands in the folder of the collection and has no passphrase.
- Client certificate: the first enabled one in `collection.config.certificates` whose domain fits the address of the hop. `*` stands for any text and a port may follow. One in `context.options` is offered to the first site only.
- TLS: `context.options` has `verify_tls`, `ca_path` (PEM, added to the authorities of this Mac, or used alone when `system_cas` is off) and a client certificate with its passphrase. The files are read again for every connection. Another file, content or passphrase gets a new connection, and an empty file is refused instead of counting as none.
- Proxy, chosen anew for every hop and for the token server of OAuth 2.0: `collection.config.proxy` comes first (`Off` is direct; `Custom` may hold variables in every field, and its bypass list decides). With `Inherit`, `context.options.proxy` counts: `ThisMac` (the default), `Direct`, `Through("scheme://host:port")` with `proxy_auth` as `user:password`, or `Script(address)` for a PAC file. `proxy_bypass` belongs to the last two.
  - `ThisMac` reads `HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY` and `NO_PROXY` first, in small or capital letters, then the settings of macOS. `localhost`, `127.0.0.0/8` and `::1` go direct there. A raw exchange (`Exchanges`) treats `ThisMac` as direct.
  - Every proxy failure has the kind `Proxy`. The timeline names the proxy without its sign-in, which is hidden everywhere, and the target never gets it.
  - A PAC script is read for up to 5 s, kept for 5 minutes and asked once for each scheme, host and port until the network changes. One that names a kind macOS leaves out (`SOCKS5`, `SOCKS4`, `HTTPS`, `HTTP`), cannot be read or does not answer within 10 s ends the send. It never goes direct instead.
- Version of HTTP: `settings.http_version` of the request, then of the collection (`http_version`, for GraphQL `graphql_version`), then `context.options.version`. `Auto` offers `h2` and `http/1.1` to an `https` address and goes on with what the server chose, on the same connection; an `http` address gets HTTP/1.1. `Http2` takes nothing else, and speaks HTTP/2 at once to an `http` address. A token of OAuth 2.0 is never fetched with less than `Auto`.
  - Sends to the same site share one connection. The timeline says so (`Connected { reused: true }`, a line "Used the open HTTP/2 connection to …"), and also names the typed headers that HTTP/2 does not carry, GOAWAY and RST_STREAM with their codes, and a request that went out again. A request goes out at most 3 times, HTTP/2 and HTTP/1.1 counted together, and never again when the server may have handled it, unless repeating its method does no harm (`net.h1.may_repeat`).
  - A server that wants HTTP/1.1 (code 13) gets it at once for a request that it has not handled, and for all others in the next 10 minutes. With `Http2` the send ends instead and says why.
  - An `http` address behind a proxy that is not a tunnel gets HTTP/1.1. With `Http2` that send is refused.
  - `Hub.new(n)` makes a hub without HTTP/2: `Auto` is HTTP/1.1 there, and `Http2` is refused.
- Refused with the number of their work item: gRPC B20, WebSocket B21.

## NTLMv2

Set `auth.mode` to `Ntlm` on the request, a folder or the collection. The nearest explicit setting wins. With an empty domain, `DOMAIN\user` and `user@domain` supply it. The password can be a template or a stored secret.

`Sends` uses HTTP/1.1 for NTLM, even with HTTP/2 selected. Two bodyless GETs to the same URL ask for the available schemes and the challenge. Only the final request carries the requested method, body and proof. The server must protect GET on this path too. A closed handshake starts over once. Once the transport has accepted any bytes of the final request, the sender never repeats it for sign-in. A final 401 is the server's answer. The same worker can use an authenticated connection again for the same origin, Host, credentials and transport settings. An origin change always ends NTLM, even with `forward_auth`.

`request.auth.ntlm` handles the messages without I/O to the server. The two strings it returns are sensitive Authorization values. The sender hides the account, password and exchanged tokens from its timeline and log.

```blood
pub struct Account { user: str, domain: str, password: model.Secret }
pub enum Scheme { Ntlm, Negotiate }
pub enum Error { Malformed, Legacy, Entropy, TooLarge, Mechanism }
pub fn offer(head: model.contract.ResponseHead) -> Option<Scheme>
pub fn Scheme.start(s: Scheme) -> str
pub fn Scheme.answer(s: Scheme, head: model.contract.ResponseHead, account: Account) -> str
    needs { std.sys.Clock, std.sys.Random } fails { Error }
```

The sender prefers NTLM and accepts Negotiate with NTLM. Kerberos, NTLM proxy authentication (407), NTLMv1 and LM are unsupported. The separate load engine uses `net.pool.drive` directly and does not perform this exchange.

## OAuth 2.0

A send whose sign-in is OAuth 2.0 looks for its token first: in memory, then in the Keychain. The name there (`request.auth.oauth2.slot`) is a hash of what is really asked for: the grant, the addresses, the client, the person, the credentials ID, and every `scope`, `audience` and `resource` that goes out, also from the extra parameters. No client secret, password or token is part of it. `request.auth.oauth2.named` makes a plan that is enough for the name, and takes no other secret than one in the name itself.

A token that ran out is renewed (`auto_refresh`), or a new one is asked for (`auto_fetch`). When the server refuses to renew and `auto_fetch` is off, the send ends and the old token stays. Sends that need the same token wait for the first of them. When there is no token of the kind that was chosen (`token_source`), the request is not sent.

The token request is in the timeline as an exchange with the cause `Oauth2`. None of its events is passed on. When it fails, the request is not sent and `Failure.kind` is `SignIn` (`Proxy` when the proxy on the way failed), also when the token server refused the connection, closed it or did not answer in time: `detail` names its host and the reason then.

What the token server answered is in the timeline, with its secrets hidden, only when all of it arrived and it reads as an answer of OAuth 2.0 in JSON or as a form. Of every other one the timeline says how many bytes came. `Location` and other headers with an address are shown without sign-in, query and fragment.

The grants with a browser need a person, so they work only when `job.attended` is set:

1. The send reports `SignIn { address, callback, listens }`. Open `address` in a browser; it is `http` or `https`, but it comes from the collection.
2. When `address` is empty, this app could not get the port of `callback`. Another program may have it and would get the answer, so open nothing on your own. `Sends.answer(id, "")` goes on without the port: `SignIn` comes again, with the address and without `listens`.
3. When `listens` is set, the send hears of the way back by itself. Otherwise, or when the browser cannot get back, pass the address where it ended to `Sends.answer(id, address)`. It has to be the callback URL: the same scheme, host, port and path, every parameter that `callback` has, and the `state` of this sign-in exactly once. Another one ends the send. One without an answer (`request.auth.oauth2.has_answer`) changes nothing.
4. A visit of the port that does not fit, an error without the right `state` included, gets a page that says so, and the wait goes on.
5. After five minutes, or after `Sends.cancel(id)`, it ends.

`job.aim` changes what the job is for. The address of the request does not matter for these two:

- `SignIn` asks for a new token, also when the old one is still good, reports `Token { lasts }` with the milliseconds it is good for, and ends with `Finished` without sending the request.
- `SignOut` clears the token, in memory and in the Keychain. Every sign-in for it that was asked for before that ends with `SignIn` as its failure and leaves no token behind, also one that waits for the browser. When the Keychain refuses, the job fails with `SignIn`: the token is still stored there. No send uses it until the app closes, but a load test and the next start of the app still find it.

When the Keychain does not take a new token, the old one is removed if possible and the new one is used until the app closes. The next exchange in the timeline has the line `request.send.UNSAVED` then. A job with `SignIn` reports `Token` and ends with a failure that says the same.

Load tests take only a token that is in the Keychain already. They look for it with `request.send.levels(job)`, like every send.

## What TLS can say

`mac.tls.Tls` makes its connections with Network.framework: TLS 1.2 and 1.3. By ALPN it offers `http/1.1`, `h2` before it when `WireOptions.offer_h2` is set, and only `h2` when `version` is `Http2`. A refused certificate always ends the send, and `Failure.detail` is a sentence for the person.

| `Failure.kind` | When |
|---|---|
| `Tls(Expired)` `Tls(NotYetValid)` `Tls(WrongHost)` `Tls(UnknownIssuer)` `Tls(Revoked)` | macOS did not accept the certificate of the server for this reason |
| `Tls(NeedsCertificate)` | the server wants a client certificate, or did not take the one it got |
| `Tls(Handshake)` | everything else: no common version or cipher, no TLS at all, or a rule of macOS such as at most 825 days of validity |
| `Timeout` in phase `Tls` | the server took the connection and never finished the handshake |
| `MissingFile` | a CA, certificate or key file is not there or cannot be read |
| `InvalidRequest` | such a file is there and cannot be used, with the reason: wrong passphrase, a kind of key macOS does not take, a key of another certificate, no regular file (a folder, a pipe, a device), more than 1 MB, or locked with more than 2,000,000 rounds. Up to that number a key takes less than a second to open; the time limit does not run out meanwhile, a cancel works at once |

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
    fn seen(key: Option<Snapshot>, url: str) -> Vec<Cookie>  // those that go to url, all for an empty one; it does not count as a use
    fn snapshot() -> Snapshot
    fn offer(key: Snapshot, url: str) -> str
    fn record(key: Snapshot, url: str, lines: Vec<str>)
    fn changes(key: Snapshot) -> bool
    fn rotates(key: Snapshot) -> bool
    fn stale(key: Snapshot) -> bool
    fn finish(key: Snapshot, decision: Decision)
}
pub enum request.cookie.Decision { Merge, Ordered, Discard }
pub fn request.cookie.join(own: str, jar: str) -> str
```

Create one opaque `Snapshot` per attempt and finish it once in report order. The worker calls `offer` and `record` with the actual URL of each hop. Each view sees its own writes and the jar as it was at launch. The jar saves a site's earlier contents only when that site changes. `changes` tells the runner that a write may affect later requests. `rotates` singles out a change to a cookie offered on the same hop. `stale` compares the offers against the latest jar at each original send time, so expiry during a wait alone never requires another send. `Merge` applies the writes with the original expiry times and the usual limits. `Ordered` shifts only positive Max-Age deadlines by the time the answer waited for its turn. Absolute Expires, immediate deletions and time between hops are preserved. `Discard` drops the writes.

`Secure` cookies go to https and to this Mac, and as in RFC 6265bis only those two may set one. Plain http from elsewhere can neither replace nor delete such a cookie, nor set one of the same name that would be sent to the same addresses. A `__Secure-` name needs `Secure`; `__Host-` needs `Secure`, a written `Path=/` and no `Domain`. Upper and lower case count as the same there.

A cookie for a public ending such as `co.uk`, also written `co.uk.`, is refused by a short built-in list, not by the full public suffix list.

The jar holds at most 180 cookies for one site, which is the name below the public ending with everything under it, and 3,300 together. When there are more, expired ones go first, then those without `Secure`, then the others; in each group those that were set or sent the longest ago.

`SameSite` is kept and shown but blocks nothing, because a client has no page a request could come from.

## Redirects

```blood
pub struct request.redirect.Private { headers: Vec<str>, param: str, value: str }   // what the sign-in and the secrets of this send wrote
pub fn request.redirect.Trail.new(limit: u32, forward_auth: bool, move own: Private) -> Trail   // limit counts up to 100
pub fn request.redirect.Trail.turn(t: Trail, request: WireRequest, head: ResponseHead) -> Turn   // Stay, Go(url), Refuse(TooMany | Circle | BadAddress)
pub fn request.redirect.Trail.follow(mut t: Trail, mut request: WireRequest, head: ResponseHead, to: str)
pub fn request.redirect.same_site(a: str, b: str) -> bool
```

301, 302 and 303 turn every method but HEAD into GET without a body; 307 and 308 repeat the request. Another scheme, host or port gets no `Authorization`, `Cookie`, `Host`, `x-amz-*`, common token headers, the header a sign-in wrote, whatever its name, nor a header that a secret was filled into. A secret typed as text counts from 8 characters on, because `Content-Type` and others have the letters of a shorter one by chance. When the `Location` repeats the API key of the query, that parameter is left out. `settings.forward_auth` keeps them except `Host`, `x-amz-*` and a sign-in from the address.

Everything else goes along to the other site, as in other clients: a secret that the person put into the path or the query and that the server repeats in `Location`, and the body of a request after 307 or 308 with the secrets in it. The timeline hides them there too.

An answer that is not followed, because of the limit, a circle or a broken `Location`, is the result, and the log says why.

API READY
