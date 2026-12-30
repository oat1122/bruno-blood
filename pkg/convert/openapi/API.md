# Read OpenAPI 3.x and Swagger 2.0

```blood
namespace convert.openapi
pub struct Options {
    group: model.OpenapiGroup = .Tags
    auth: model.OpenapiAuth = .Request
    name_from: model.OpenapiName = .Summary
}
pub struct Read {
    collection: model.Collection
    entries: Vec<convert.postman.Entry>
    environments: Vec<model.Environment>
    warnings: Vec<convert.postman.Warning>
}
pub fn is_spec(text: str) -> bool
pub fn read(text: str, options: Options, mut ids: model.Ids) -> Read fails { model.Problem }

namespace collection.exchange.openapi
pub fn read(path: str, options: convert.openapi.Options, mut ids: model.Ids) -> collection.exchange.bruno.Import
    needs { model.contract.Files } fails { model.Problem }
```

`is_spec` looks for a supported top-level version. `read` takes one JSON or YAML document and requires a `paths` object.
The same text, options and initial `model.Ids` give the same entries in the same order. A folder comes before its children.
An [entry](../postman/API.md) contains a document and its parent ID. The root parent is `model.Id.none()`.

- `group` uses the first tag (`.Tags`) or folders for the URL segments (`.Path`). Tag names retain Unicode letters,
  combining marks and digits. Different first tags keep separate folders even when their file names collide.
- The last occurrence of a repeated key wins. YAML gives one warning per document. For `<<`, explicit keys
  win, then earlier maps in a merge list. Merges use the same alias budget as other YAML values.
- Whole path segments use `:id`. Mixed segments such as `{id}.json` use `{{id}}.json` and request `pre_vars`.
- Media types and HTTP authentication schemes ignore case and parameters. Text fields join lists with commas
  and keep objects as JSON. XML list elements use the item schema’s `xml.name` or `item`.
- OpenAPI response examples without a numeric status (`default`, `4XX`) use status zero and empty status text.
- `auth` puts operation sign-ins on requests (`.Request`) or lets requests share a collection sign-in (`.Collection`).
- `name_from` selects `.Summary`, `.OperationId`, `.Description` or `.Path`. Names fall back to the path.
- Server environments come with the collection. An operation can override the server using request variables.
- Literal sign-ins stay in parameters, headers, form fields and examples. The warning names the field and omits
  its value. OpenAPI and Postman share `convert.postman.sign_in_warning(place: str, name: str, value: str) -> Option<str>`.
  Security schemes use variable placeholders, which need no warning.
  Links generate response scripts in `Script.javascript`. The reader never runs a script.
- Local JSON Pointers can address the whole document. Each distinct external reference is omitted and reported once.
  Addresses with user info, query strings or other sensitive components are redacted in the
  [warning](../postman/API.md), which contains the place and a `model.Problem`.
- The reader limits the specification to 64 MiB, nesting to 96 levels, alias expansions to 4,096, document size to
  500,000 values, the reference stack to 8,192 frames and the operation count to 30,000. Generated values and
  cached renderings have a separate 64 MB budget. Repeated schemas reuse samples by request or response role.
- The output budget is 128 MB including rows, variables and saved copies. A request and its example list each
  have a 32 MB limit. Oversized examples cause a size problem. Schema merging indexes enum values, properties
  and required names to avoid scanning the second list for every member of the first.

The file reader reads one regular UTF-8 file, assigns safe paths, and puts warnings in the import report.
Pass the result to `collection.exchange.save`. Reading alone writes nothing.

Run `sh compat/openapi.sh` to compare with the [recordings](../../../compat/openapi/differences.md).
Run `tools/queue.sh alone tools/blood.sh test pkg/convert/openapi --release --tag slow --show-output`
for the hostile inputs and the 5,000-operation measurements.

API READY

## Write OpenAPI 3

```blood
namespace convert.openapi.write
pub enum Version { V303, V310 }
pub enum Format { Json, Yaml }
pub struct Options { version: Version = .V303, format: Format = .Json }
pub struct Written { text: str, notes: Vec<Note> }
pub struct Note { entry: u64, text: str }
pub fn write(collection: convert.postman.Whole, environments: Vec<model.Environment>, options: Options) -> Written
```

Pass the collection and entries from `read` in [Whole](../postman/API.md), plus the environments in display order.
The default is compact OpenAPI 3.0.3 JSON. Select `.V310` for 3.1.0 or `.Yaml` for block YAML.
Nothing is executed or read from disk. Show the notes alongside the result. `entry` starts at 1 and counts folders too, 0 is the whole collection.

- The first occurrence sets path and method order. Repeated operations stay in a flat `x-bruno-variants` list.
  Operation IDs use the folder and request names, with a numeric suffix for collisions. Folder names precede
  request tags. The reader groups by the first tag and normalizes spaces in folder names to underscores.
- Enabled `baseUrl` variables supply servers, collection first. Each server uses its own defaults.
  An override on a request or an unrelated literal host produces an operation server.
- Each operation uses the nearest explicit sign-in. HTTP Basic, Bearer, Digest, API key and the four OAuth 2
  flows have standard schemes. AWS uses an API Gateway extension. Signing material is never serialized.
- Examples infer JSON object properties and array items from the first element. XML, text and SPARQL use
  string examples. File paths and binary data stay out of the document. Saved responses are grouped by
  status and media type, with the first schema per media type and the first headers per status.
  The reader recreates example requests from the operation and adds a response for the default 200.
- Secret variables stay as placeholders. User info, literal credentials in recognized fields and suspicious
  text are suppressed. Documents and descriptions lose only the lines that may hold a credential, and keep a line such as
  `Authorization: Bearer <token>`. Review free text before sharing. Arbitrary unlabelled strings cannot be classified reliably.

Run `tools/blood.sh test pkg/convert/openapi` for both directions and
`tools/queue.sh alone tools/blood.sh test pkg/convert/openapi/write --release --tag slow --show-output`
for ten exports per format with 5,000 requests.
