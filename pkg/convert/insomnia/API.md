# Read Insomnia exports

```blood
namespace convert.insomnia
pub struct Read {
    collection: model.Collection
    entries: Vec<convert.postman.Entry>
    environments: Vec<model.Environment>
    warnings: Vec<convert.postman.Warning>
}
pub fn is_export(text: str) -> bool
pub fn read(text: str, mut ids: model.Ids) -> Read fails { model.Problem }

namespace collection.exchange.insomnia
pub fn read(path: str, mut ids: model.Ids) -> collection.exchange.bruno.Import needs { model.contract.Files } fails { model.Problem }
```

`is_export` looks at the names at the top level only: `_type: export`, `__export_format` and `resources` of version 4, or
`type: collection.insomnia.rest/5…` and `collection` of version 5. `read` takes both as JSON or YAML.
The same text and initial `model.Ids` give the same entries in the same order. A folder comes before its children.
An [entry](../postman/API.md) contains a document and its parent ID. The root parent is `model.Id.none()`.

- Every environment also has the values of the base environment, as `user.roles[0]`. All values of a private one are secret.
- A password, token, key or secret of a sign-in is `Unsaved`, on its way to the Keychain. A literal `Authorization` header
  and `name:password@` in the address become the sign-in. What stays as text gets the warning of `convert.postman.sign_in_warning`.
- `{{ _.name }}` becomes `{{name}}`. The tags `uuid` and `now` become `{{$guid}}`, `{{$isoTimestamp}}` and `{{$timestamp}}`.
  Other tags stay as text, with one warning for each request, folder or environment.
- Scripts are in `Script.javascript`, letter for letter. The reader never runs one.
- gRPC, WebSocket and Socket.IO requests, unit tests, other workspaces and unknown things are left out, each with a warning.
- No warning and no problem repeats a value. Names of folders, requests, environments and workspaces are in them.
- The limits are 64 MiB of text, 96 levels of nesting (also of folders), 4,096 YAML aliases, 3,000,000 values (in YAML names
  count too), and 30,000 requests, folders and environments each. Rows, entries and shared environment values have a
  budget of 160 MB. More than that is a `Problem`.

The file reader reads one regular UTF-8 file, assigns safe paths, and puts warnings in the import report.
Pass the result to `collection.exchange.save`. Reading alone writes nothing.

Run `sh compat/insomnia.sh` to compare with the [recordings](../../../compat/insomnia/differences.md).
Run `tools/queue.sh alone tools/blood.sh test pkg/convert/insomnia --release --tag slow --show-output` for the hostile
inputs and the 5,000 requests. In a debug build the time limits do not hold: `--skip-tag slow`.

API READY
