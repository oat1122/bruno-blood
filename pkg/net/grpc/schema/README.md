# Runtime protobuf API

Use `net.grpc.schema` from the call worker. Only tests read files. Keep the returned [Book](book.blood) intact and reuse it for all calls on the same schema.

```blood
read(files: [File]) -> Book fails { model.Problem }
imports_of(file: File) -> Vec<(str, u32)> fails { model.Problem }
from_descriptors(bytes: [u8]) -> Book fails { model.Problem }
missing(bytes: [u8]) -> Vec<str> fails { model.Problem }
Book.method(book: Book, path: str) -> Option<view Method> from { book }
example(book: Book, message: str) -> str
encode(book: Book, message: str, json: str) -> std.bytes.Bytes fails { model.Problem }
decode(book: Book, message: str, bytes: [u8]) -> str fails { model.Problem }
question(q: Question) -> std.bytes.Bytes
answer(bytes: [u8]) -> Answer fails { model.Problem }
```

## Files and calls

- Give [read](read.blood) one `File { path, text }` per source, including dependencies. Use paths relative to the include roots. `imports_of` says what a file wants and in which line, without the files that everybody has. An import first matches its entry in `File.finds` (as written, and the path of the file that is meant), then a path of the set, then one relative to its importer. The [well-known types](builtin.blood) are available even with no files. Syntax errors carry a one-based line and a detail with the file name.
- Iterate `book.services`, then `service.methods`. Both have `comment`. Look up `/pkg.Service/Method` before adding any URL subpath. A method carries `input`, `output`, `client_streaming` and `server_streaming`. Pass its input name to `example` and `encode`, its output name to `decode`. Names in `book.messages` and `book.enums` include the package and enclosing messages, without a leading dot.
- The caller handles gRPC envelopes, compression, deadlines, cancellation and trailers. All byte arguments and results here are plain protobuf payloads.

## Reflection

Use the same [question and answer](reflection.blood) functions for both paths.

```text
/grpc.reflection.v1.ServerReflection/ServerReflectionInfo
/grpc.reflection.v1alpha.ServerReflection/ServerReflectionInfo
```

Send `.ListServices`, then `.FileContainingSymbol(name)` for each desired service. Bruno excludes the two reflection services from its picker. Other questions are `.FileByName(path)`, `.AllExtensionNumbers(name)` and `.FileContainingExtension { name, number }`. Answers are `.Services(names)`, `.Descriptors(chunk)`, `.Extensions { name, numbers }` or `.Error { code, message }`. Server errors are distinct from a malformed reply.

Append the descriptor chunks on the same stream, checking the 8 MiB total before each append. Each chunk already has FileDescriptorSet framing. `missing` names the imports that are not in the set yet, for `.FileByName`. Call [from_descriptors](descriptors.blood) once after the dependencies arrive. A server can send imports first, last or only once. An import that never comes fails only when a message needs something of it. Exact duplicates are accepted. Conflicting files with the same path fail. Consecutive raw FileDescriptorProto messages must each start with their filename since their wire format has no boundary marker. Use the framed form when possible.

## JSON

Bruno sets `keepCase`, `defaults`, `oneofs` and `json` to true and uses String for longs, bytes and enums in `packages/bruno-requests/src/grpc/grpc-client.js`.

- Keep the declared field spelling on output so existing scripts can address the same keys. Accept it, lower camel case and explicit `json_name` on input. When two fields share a JSON name, the declared spelling still reaches both. Reject a field that is given twice, unknown request keys and conflicting oneof arms. Return the selected arm without adding a synthetic selector property. Examples include the other arms as null and stop recursive edges.
- Show implicit scalar defaults, declared proto2 defaults, empty arrays and empty maps. Omit absent explicit-presence fields without a declared default so a round trip preserves absence. Ordinary absent proto3 submessages appear as null. A missing required field fails. Unknown answer tags, unknown groups and fields with a wire type that does not fit appear as numbers under `@unknown` in their enclosing object. A special JSON form and a map entry leave them out. `@unknown` and the name of a oneof with the name of its arm are skipped on input, so an answer can go back as it is.
- Use [ProtoJSON](https://protobuf.dev/programming-guides/json/) forms for the well-known types. Accept standard and URL-safe base64, with or without padding. Emit padded standard base64, quoted 64-bit integers, enum names or unknown numeric values, and UTC timestamps. Input takes the structural forms of the original too: `{"seconds":1,"nanos":2}` for a Timestamp or a Duration, `{"value":1}` for a wrapper, `{"fields":{}}` for a Struct, `{"type_url":"","value":""}` for an Any. Resolve Any locally by the final segment of its type URL. The codec never fetches a type: an Any of an unknown type, or with bytes that do not fit, stays `type_url` and `value`. A time out of range stays `seconds` and `nanos`. Text that is not UTF-8 is shown with replacement characters. A whole double is written without `.0`.
- Repeated numeric fields accept either [wire encoding](https://protobuf.dev/programming-guides/encoding/). Emit packed by default after proto2 unless overridden. Map entries use the last value for a repeated key.

## Scope and checks

Inputs are bounded at 8 MiB per source set, descriptor set and reflection reply, 64 MiB per payload, 256 MiB of JSON for one payload, 2,048 files, 65,536 declarations, 65,536 fields or enum values in one of them, an import depth of 128, 32 nested declarations and 200 nested messages in a payload. The example stops at 12 levels or 8,192 fields. Groups, `extend`, custom options, `descriptor.proto`, all numbers and texts that protoc takes as an option or a default, and the features of editions 2023 and 2024 for the file, a message and a field are read. Extensions are fields named `[package.name]`. This is a runtime reader for message and service definitions. It does not generate code, enforce every protoc visibility or reservation rule or interpret custom options.

```sh
tools/blood.sh check --all-errors
tools/blood.sh lint pkg/net/grpc/schema/
tools/queue.sh alone tools/blood.sh test pkg/net/grpc/schema/ --release --show-output
```

[Local corpus](corpus_tests.blood) uses this machine's read-only Bruno and Blood v0.0.26 source trees. Both hello services have the same full name, so the SSL fixture gets its own book. The timed book combines the other five Bruno files with six Blood files. Timing excludes disk reads. Each size has one warm-up and ten timed round trips with exact JSON and wire length checks. Throughput uses decimal MB of wire data per second for a single ASCII greeting.

Release on this Mac, 2026-12-30, with other work running beside it. Reading 11 files took a median 247 µs (216–411 µs). For the 1,000,000-byte message, median encode throughput was 8,705 MB/s (7,263–9,087) and decode throughput was 9,991 MB/s (8,207–10,143). These numbers cover a single long string in memory, excluding network and framing.

[Hostile input](growth_tests.blood) of thirteen kinds, each at one size and at four times that size: the larger one took 3.9 to 4.7 times as long. 32,000 enum values took 7 ms to read, 24,000 fields 11 ms, 16,000 messages that refer to each other 18 ms, and 200,000 groups in one payload 47 ms to JSON and back.
