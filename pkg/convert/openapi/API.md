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

- `group` uses the first tag (`.Tags`) or folders for the URL segments (`.Path`).
- `auth` puts operation sign-ins on requests (`.Request`) or lets requests share a collection sign-in (`.Collection`).
- `name_from` selects `.Summary`, `.OperationId`, `.Description` or `.Path`. Names fall back to the path.
- Server environments come with the collection. An operation can override the server using request variables.
- Examples stay literal, including authorization headers and password fields. Security schemes use placeholders.
  Links generate response scripts in `Script.javascript`. The reader never runs a script.
- Local JSON Pointers can address the whole document. Each distinct external reference is omitted and reported once.
  A [warning](../postman/API.md) contains the place and a `model.Problem`.
- The reader limits the specification to 64 MiB, nesting to 96 levels, alias expansions to 4,096, arena size to
  500,000 values, the reference stack to 8,192 frames and the operation count to 30,000.

The file reader reads one regular UTF-8 file, assigns safe paths, and puts warnings in the import report.
Pass the result to `collection.exchange.save`. Reading alone writes nothing.

Run `sh compat/openapi.sh` to compare with the [recordings](../../../compat/openapi/differences.md).
Run `tools/queue.sh alone tools/blood.sh test pkg/convert/openapi --release --tag slow --show-output`
for the hostile inputs and the 5,000-operation measurements.

API READY
