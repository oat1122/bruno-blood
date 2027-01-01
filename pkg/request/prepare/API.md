# Preparing a send

Start with `request.vars.Scope {}`. Set its `layers` to the global environment, inherited environments, OAuth2, runtime, prompt and process layers supplied by the caller. Use raw names for process keys and include the leading question mark for prompts. Supply the active environment, collection, folders from outermost to innermost, collection root and transport options in `request.prepare.Context`. Preparation adds these layers and the request variables for the duration of the call.

```blood
request.prepare.wire(r: model.Request, ctx: Context, mut scope: request.vars.Scope)
    -> model.contract.WireRequest needs { std.sys.Random, std.sys.Clock } fails { Error }
request.prepare.effective(r: model.Request, ctx: Context) -> view model.Auth from { r, ctx }
request.prepare.prompts(r: model.Request, ctx: Context, layers: Vec<model.contract.VarLayer>) -> Vec<str>
request.prepare.challenge(r: model.Request, ctx: Context, move scope: request.vars.Scope)
    -> request.auth.basic.Digest fails { Error }
```

`prompts` names each `{{?name}}` the send would use and nobody gave a value for. Ask for them, and send with a layer of level `Prompt` that has them under their name with the question mark.

Use one scope per send. The sender supplies the folders in `scope.folder` and `scope.workspace`, any preloaded `(model.contract.SecretKey, model.Secret)` pairs in `scope.secrets`, and a function `unlock: fn(model.Sensitive) -> Option<str>` that opens an Unsaved value only for dispatch. The default denies access. Leave the callback unset for UI inspection. A secret counts only under its whole key, and a variable that needs one `secrets` does not have adds the key to `scope.lacking`. A missing named credential fails authentication. An unresolved template reference remains in the text. Expanded credentials and secret variables are retained in `scope.filled: Vec<model.Secret>` for redaction. Keep the resulting WireRequest away from logs and history.

An edited, nonempty query table replaces the URL query. A bare row expands its name as query text. Other rows stay one parameter when the address is encoded, also with `&` in the value. Automatic headers advertise gzip, compress, deflate and br. Host and framing are left to the transport. Over HTTP/2 the transport leaves out `Connection` and says so when a person typed it. Files stay as paths and multipart parts stay separate until upload.

## Variables and mock data

```blood
request.vars.Scope.render(mut s: Scope, move text: str, mode: Mode) -> str
request.vars.Scope.credential(mut s: Scope, value: model.Sensitive) -> Option<str>
request.fake.generate(move name: str, seed: u64, unix_ms: u64) -> Option<str>
```

Mode is Text or Json. Each render appends `Use { name, span, resolved }` to `scope.uses`. Spans are half-open byte ranges including the braces, relative to that field. Nested references point to the outer placeholder. For colouring, inspect one field at a time and clear uses between fields. Resolution stops at 48 levels or 65,536 lookups per field.

Standalone rendering uses the supplied RNG and Unix milliseconds. The wire call seeds a fresh scope from Random and reads the clock. Mock names omit the dollar prefix in generate. The 118 mock variables use local sample vocabularies plus two clock variables. Generated passwords and identifiers are for testing only.

## Authentication

```blood
request.auth.basic.apply(mut w: model.contract.WireRequest, auth: model.Auth, mut s: request.vars.Scope)
    needs { std.sys.Random, std.sys.Clock } fails { Error }
request.auth.basic.select_digest(head: model.contract.ResponseHead) -> Option<view model.contract.Header> from { head }
request.auth.basic.digest(mut w: model.contract.WireRequest, head: model.contract.ResponseHead, mut config: Digest)
    -> bool needs { std.sys.Random } fails { Error }
```

Wire calls apply. select_digest considers every WWW-Authenticate line and prefers MD5 with qop=auth over legacy MD5. For Digest, pass the original scope to challenge and call digest with the same prepared request and the 401 response head. Retry only if it returns true. Its Authorization header prevents a second retry. WSSE signs after interpolation. EdgeGrid supports in-memory POST bytes and returns StreamingBody for a file or multipart POST. Wire maps auth errors to prepare.Error.Auth.

## Response bytes

```blood
net.decode.Decoder.new(encoding: str, limit: u64) -> Decoder fails { Error }
net.decode.Decoder.push(mut d: Decoder, chunk: [u8])
net.decode.Decoder.end(mut d: Decoder)
net.decode.Decoder.step(mut d: Decoder) -> Option<Vec<u8>> fails { Error }
net.decode.text(bytes: [u8], content_type: str) -> str
net.decode.Sse.push(mut s: Sse, chunk: [u8]) -> Vec<Event>
net.decode.Sse.finish(move s: Sse) -> Vec<Event>
```

Feed each HTTP body chunk to push and call end at EOF. After each of them call step until it gives None; a cancel can come in between. The limit applies cumulatively to each stage, including identity. Discard partial output if a checksum or limit fails. Raw deflate and zlib are distinguished by the first two bytes.

For normal responses call text on the assembled bytes. It checks BOM, HTTP charset, and meta in the first 4096 bytes. Supported sets include UTF-8, UTF-16LE/BE, ISO-8859-1 through 11 and 13 through 16, Windows-1252, Windows-874 and TIS-620. The macOS transport converts Shift_JIS, EUC-JP/KR, GBK, GB18030, Big5, KOI8-R/U and the remaining Windows-125x sets to BOM-marked UTF-8 before delivery. Unknown labels use lossy UTF-8. For event streams, feed decoded bytes directly to `Sse {}`. Consume each `Event { data, name }` and call finish on normal EOF only.
