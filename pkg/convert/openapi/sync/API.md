# Compare a collection with its OpenAPI description

Pure: no disk, no network, no clock. The same input gives the same result, byte for byte. For a page use
`collection.exchange.sync`, which reads and writes the files and answers these types.

```blood
namespace convert.openapi.sync

pub fn compare(move input: Input, mut ids: model.Ids) -> Comparison fails { model.Problem }
pub struct Input { now: str, before: Option<str>, files: Vec<File>, options: Options }
pub struct File { path: str, request: model.Request }
pub struct Options { reading: convert.openapi.Options, shared: model.Auth }
pub struct Comparison { rows: Vec<Row>, about: About, before: Option<About>, sign: str, sign_before: str }
pub struct About { title: str, version: str, text: str }
pub struct Row { state: State, endpoint: str, name: str, file: str, differences: Vec<Difference>, edited: bool }
pub fn Comparison.count(c: Comparison, state: State) -> u64
pub fn Difference.text(d: Difference) -> str

pub fn plan(mut c: Comparison, mode: Mode, choices: [Choice]) -> Vec<Step> fails { Stop }
pub enum Stop { Undecided { rows: Vec<u64>, wrong: Vec<u64> }, Broken(model.Problem) }
pub enum Step { Change { row, file, request }, Create { row, folder, request }, Remove { row, file } }
pub fn result(mut c: Comparison, row: u64, choice: Choice) -> model.Request fails { model.Problem }

pub fn fingerprint(text: str) -> str fails { model.Problem }
pub fn source(text: str) -> Source fails { model.Problem }
pub struct Source { kind: SourceKind, text: str, host: str, is_private: bool }
pub enum SourceKind { Url, File, NetworkShare }
pub fn is_private_host(host: str) -> bool
pub const MOST_ENDPOINTS: u64 = 30_000
```

`now` is the description that was just fetched, `before` the one of the last sync. `shared` is the sign-in of the collection.
gRPC and WebSocket requests are not compared.

## States of a row

| State | Meaning | `Usual` does |
|---|---|---|
| `Same` | file and description agree | nothing |
| `New` | the description has it since the last time | makes the file |
| `Gone` | the description no longer has it; `edited` says that something of the person goes with the file | needs an answer |
| `There` | the description changed it | takes it |
| `Here` | the person changed it | nothing |
| `Both` | both changed it | needs an answer |
| `Own` | made by the person | nothing |
| `Missing` | the person deleted the file, the description still has it | nothing |

Without `before` nobody can say who changed something: every difference is one of the description, and there is no `Gone`.

`differences` has names and kinds, never values, so nothing secret gets on the screen. `text` makes a sentence of one.
A field that the schema allows and the sample leaves out is no difference. For JSON at most 200 places are listed.
A body that is no JSON, or has more than 75,000 members in one place, is never changed by `Take`; the row then says only that the
description changed the JSON body.

## Choices

- `Keep`: the file stays as it is, also in a conflict.
- `Take`: the fields of the description with the values of the person. Rows and JSON fields that the description does not have go,
  so a row that the person added is a conflict first. Name and docs change only when the description changed its own.
- `Restore`: like `Take`, and a value whose type is wrong becomes the sample.
- `Reset`: everything that the description says, values too.
- `Remove`: the file goes to the Trash.

With all of them scripts, tests, variables, assertions, settings, examples, tags, the place in the order and the name of the file
stay. `Take` and `Restore` keep the address too, as only the way the server is written can differ.

Modes: `TextOnly` changes no request. `Reset` is `Reset` for every endpoint of the description and makes the missing files; nothing
is removed. `Sync` does the choice of each row.

## Limits

Only what is in the text is used: a reference to another file or address is never followed, and fails or stays empty. A text of
more than 64 MiB, 96 levels, 30,000 endpoints, or whose schemas unfold without end, is refused with a `model.Problem`. Swagger 2.0
is refused as in Bruno.
