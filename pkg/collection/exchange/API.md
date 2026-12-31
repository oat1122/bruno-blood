# Read a Bruno collection

```blood
namespace collection.exchange.bruno
pub fn read(path: str, mut ids: model.Ids) -> Import needs { model.contract.Files } fails { model.Problem }
pub struct Import {
    collection: model.Collection
    entries: Vec<Entry>
    environments: Vec<model.Environment>
    dotenv_names: Vec<str>
    report: Vec<Issue>
}
pub struct Entry { item: model.Item, document: convert.bru.Document, source_path: str }
pub struct Issue { path: str, problem: model.Problem }

namespace convert.bru
pub enum Kind { Request, Folder, Collection, Environment, Workspace }
pub enum Document {
    Request(model.Request)
    Folder(model.Folder)
    Collection(model.Collection)
    Environment(model.Environment)
    Workspace(model.Workspace)
    App(model.AppFile)
    Script(model.ScriptFile)
}
pub struct Read { document: Document, warnings: Vec<model.Problem> }
pub fn read(text: str, kind: Kind, mut ids: model.Ids) -> Read fails { model.Problem }
pub fn configure(text: str, mut result: Read, mut ids: model.Ids) fails { model.Problem }

namespace convert.yml
pub fn read(text: str, kind: convert.bru.Kind, mut ids: model.Ids) -> convert.bru.Read fails { model.Problem }
```

Pass a collection directory and the caller's id generator. Root failures stop the import.
Read the report for skipped children, unmapped fields
and JavaScript awaiting translation. Treat JavaScript checks as `NotRun`.
Entries are linked by `item.parent` (none at root), ordered within each parent, with new sequence
numbers. `item.path` is a proposed relative destination, `source_path` identifies the input.
No files are written. All documents have empty destination source. Keep the import untrusted.

The folder reader prefers `opencollection.yml`, otherwise it requires `bruno.json`.
It skips symbolic links and limits a file to 8 MiB, all file reads to 128 MiB and directory
nesting to 20. The text readers also limit YAML depth to 48 and BRU input to 100,000 lines.
Run `sh compat/formats.sh` to compare both readers and exercise the folder importer.

# Write it as a new collection

```blood
namespace collection.exchange
pub fn save(move from: collection.exchange.bruno.Import, parent: str) -> Saved
    needs { model.contract.Files, model.contract.Secrets } fails { collection.edit.Error }
pub struct Saved { folder: str, requests: u64, report: Vec<collection.exchange.bruno.Issue>, bare: Vec<Bare> }
pub struct Bare { source: str, secrets: Vec<str> }
```

It takes what the `read` of `bruno`, `bundle`, `postman`, `insomnia` and `openapi` answers. The folder appears in `parent` when it is whole, and not at all when the
disk refuses. Then the secrets go to the Keychain, and the report has those it refused. Every environment keeps its name, unless
another one has the same or it has none; its file gets a name that is free, and the report says so when that is not the name of
the environment.

The Keychain may still have secrets of a collection that was in the same place. No file of the new one leads to them:
- A secret gets a name that is free in the new files and in the Keychain.
- What is under the name of a new environment is deleted, because the secrets there have the names of the variables.
- When the Keychain does not say what it has, the collection comes without passwords and secret variables, and so does one
  environment whose old secrets cannot be deleted. The report says so once.

# Bring a workspace of Bruno

```blood
namespace collection.exchange.workspace
pub fn is_one(folder: str) -> bool needs { model.contract.Files }
pub fn bring(path: str, parent: str, mut ids: model.Ids) -> collection.exchange.Saved
    needs { model.contract.Files, model.contract.Secrets } fails { collection.edit.Error }
```

`bring` reads `workspace.yml` in `path` and writes `parent/<name>/` with `workspace.api`, the environments of `environments/*.yml` and one
folder for each collection of the list, wherever that was. It fails only when the workspace itself cannot be read or written. A
collection that cannot be brought is in the report and the others are there. One that is not on this Mac stays in the list when it has
a Git address, so it can be cloned, and is left out when it has none. Bruno keeps secrets outside of these files, so their names come
without values. `Saved.folder` is the workspace, not a collection.

# Read any kind, and say what happened

```blood
namespace collection.exchange.any
pub fn label(kind: collection.exchange.source.Kind) -> str
pub fn read(path: str, within: str, kind: collection.exchange.source.Kind, options: convert.openapi.Options, mut ids: model.Ids) -> collection.exchange.bruno.Import
    needs { model.contract.Files } fails { model.Problem }
pub fn document(path: str, within: str, kind: collection.exchange.source.Kind, options: convert.openapi.Options) -> Result<collection.exchange.bruno.Import, str>
pub fn in_memory(bytes: [u8], kind: collection.exchange.source.Kind, options: convert.openapi.Options) -> Result<collection.exchange.bruno.Import, str>
pub fn environments(path: str, mut ids: model.Ids) -> Result<Environments, str> needs { model.contract.Files }
pub struct Environments { environments: Vec<model.Environment>, notes: Vec<collection.exchange.words.Note> }
pub layer NoKeys: model.contract.Secrets

namespace collection.exchange.words
pub struct Note { place: str, text: str }
pub fn told(path: str, report: Vec<collection.exchange.bruno.Issue>) -> Vec<Note>
```

The window and the command line read through `any` and speak through `words`, in Thai. A text in a `Result` is for the person.
`NoKeys` refuses every secret: `save` with it writes the collection without them, and `Saved.bare` says which they were.
