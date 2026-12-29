# `collection` and `store.disk`: reading, writing and opening files

The format is `docs/format.md`, the types are `pkg/model/API.md`.

## `store.disk`

```blood
pub bundle Disk = { LibSystem, Renames.Mac, Volume }               // the real disk
pub layer Volume: model.contract.Files needs { std.sys.Fs, Trash, Renames }
pub layer Journal(folder: str): model.contract.Files needs { model.contract.Files }   // keeps plans in a folder of the app
pub shareable service Renames { fn swap(a: str, b: str), fn place(from: str, to: str) }   // both fail { std.sys.IoError }
pub shareable service Trash { fn put(path: str) fails { model.contract.FileError } }
pub layer Trash.Missing: Trash                                     // refuses; the macOS layer belongs in pkg/mac/trash
pub struct Shelf { folder: str }                                   // one small file per key, for app data
pub fn Shelf.get(s: Shelf, key: str) -> Option<Vec<u8>> needs { model.contract.Files } fails { model.contract.FileError }
pub fn Shelf.put(s: Shelf, key: str, content: [u8]) needs { model.contract.Files } fails { model.contract.FileError }
```

```blood
provide { std.sys.SystemFs, std.tasks.PoolTasks } { provide { store.disk.Trash.Missing } { provide { store.disk.Disk } { ... } } }
```

A program that changes collections also provides `store.disk.Journal(folder)` after it, with a folder that belongs to the
app. Without it a change that the app does not finish because it dies stays half done. `LibSystem` is C code: a package
that uses `Disk` needs a chain of `allow_ffi: true` in the manifests from a package that no other one depends on.

Tests use `model.contract.Files.Fake`.

## `collection.open`

```blood
pub struct Tree { folder: str, name: str, problem: Option<model.Problem>, items: Vec<model.Item>,
                  environments: Vec<EnvironmentItem>, links: Vec<str>, read: u64 }
pub struct EnvironmentItem { name: str, path: str, problem: Option<model.Problem> }
pub struct Index
pub fn Index.empty() -> Index
pub fn recall(shelf: store.disk.Shelf, folder: str) -> Index needs { model.contract.Files }
pub fn remember(shelf: store.disk.Shelf, folder: str, index: Index) needs { model.contract.Files } fails { model.contract.FileError }
pub fn scan(folder: str, mut index: Index, before: Vec<model.Item>, mut ids: model.Ids) -> Tree
    needs { model.contract.Files, std.tasks.Tasks } fails { model.contract.FileError }
pub fn load(path: str, mut ids: model.Ids) -> collection.format.Reading needs { model.contract.Files } fails { model.Problem }
pub fn load_script(path: str, mut ids: model.Ids) -> model.ScriptFile needs { model.contract.Files } fails { model.Problem }
pub fn script_path(path: str) -> str
pub fn secret_names(folder: str, skip: str) -> Vec<str> needs { model.contract.Files, std.tasks.Tasks } fails { model.contract.FileError }
```

- Opening: `let index = recall(shelf, folder)`, `collection.edit.open(folder, mut index, [], mut ids)`, then `remember` when
  `tree.read > 0`. `scan` is for looking again at a collection that is open.
- `secret_names` fails when any file cannot be read, because a name in it could be given away. Then store no secret.
- `items` are top to bottom as on screen; a folder is followed by what is in it. `item.path` is relative to `folder`.
- To look again, pass the old `tree.items` as `before`: what is still there keeps its id.
- A broken file is an item with a `problem`. `scan` fails only when the collection folder itself cannot be read.
- `load` takes an absolute path and fills in the script from the `.lua` beside it. `folder.api` and `collection.api` need
  not exist. The document gets a new id; put the item's id over it when the screen needs them equal.

## `collection.format`

```blood
pub enum Document { Request(model.Request), App(model.AppFile), Folder(model.Folder), Collection(model.Collection),
                    Environment(model.Environment), Workspace(model.Workspace) }
pub fn Document.source(d: Document) -> view str from { d }
pub struct Reading { document: Document, problems: Vec<model.Problem> }
pub fn Reading.can_save(r: Reading) -> bool
pub fn Reading.plain_secret(r: Reading) -> Option<model.Problem>
pub enum WriteError { Unsaved(str), Broken(model.Problem), Unwritable(str) }
pub fn read(bytes: [u8], mut ids: model.Ids) -> Reading fails { model.Problem }
pub fn write(document: Document) -> str fails { WriteError }
pub fn settle(mut document: Document, move text: str)
pub fn detach(mut document: Document)
pub fn blank_request(kind: model.RequestKind) -> model.Request
pub struct SecretCopy { from: str, to: str }
pub fn rename_secrets(mut document: Document, base: str, taken: Vec<str>) -> Vec<SecretCopy>
pub struct NewSecret { name: str, value: model.Secret }
pub fn take_secrets(mut document: Document, base: str, taken: Vec<str>) -> Vec<NewSecret>
pub fn secrets_in(bytes: [u8]) -> Vec<str>
```

- `write` gives the text of the file and touches no disk. After the text is on disk, `settle` makes the document belong to it.
- Start a new request with `blank_request`, so GraphQL starts as POST with a GraphQL body.
- `write` refuses a document with an `Unsaved` secret: put it in the Keychain first and make the field `Stored(name)`.
  In an environment that name must be the name of the variable, or nothing is written.
- A name missing in the file is empty in the document; show the file name then, as `Tree` does.

## `collection.edit`

```blood
pub enum Error { Changed(str), Disk(model.contract.FileError), Document(collection.format.WriteError),
                     Broken(model.Problem), Refused(str) }
pub fn open(folder: str, mut index: collection.open.Index, before: Vec<model.Item>, mut ids: model.Ids) -> collection.open.Tree
    needs { model.contract.Files, std.tasks.Tasks } fails { model.contract.FileError }
pub fn save(path: str, mut document: collection.format.Document) needs { model.contract.Files } fails { Error }
pub fn save_script(path: str, mut script: model.ScriptFile) needs { model.contract.Files } fails { Error }
pub struct Replacement { path: str, was: str, text: str }
pub fn replace(files: Vec<Replacement>) -> (u64, Option<Error>) needs { model.contract.Files }
pub fn create(folder: str, mut document: collection.format.Document) -> str needs { model.contract.Files } fails { Error }
pub fn rename(path: str, name: str, file: str) -> str needs { model.contract.Files } fails { Error }
pub fn move_into(path: str, folder: str) -> str needs { model.contract.Files } fails { Error }
pub fn reorder(root: str, order: Vec<model.Item>, at: u64) -> Vec<model.Seq> needs { model.contract.Files } fails { Error }
pub struct Duplicate { path: str, secrets: Vec<collection.format.SecretCopy> }
pub fn duplicate(path: str, name: str, taken: Vec<str>) -> Duplicate needs { model.contract.Files } fails { Error }
pub fn delete(path: str) needs { model.contract.Files } fails { Error }
pub fn file_name(name: str) -> str
```

- Paths are absolute: a `.api`, `.lua` or `.js` file, or a folder. The `.lua` of a request goes along everywhere.
- Every function does all of its change or nothing. When the app dies in between, `open` undoes it the next time.
- `Changed` means another program made, changed or deleted the file since it was read. Nothing was written; ask the user.
- `create` picks a free file name from the name in the document and answers the new path.
- Before `rename` or `reorder`, save an open document; after it, load the document again.
- `duplicate` refuses to copy a password in clear, and a broken file whose secrets it cannot rename.
- `duplicate` answers the secrets to copy in the Keychain. After renaming an environment, or moving something to another
  collection, the caller must move the Keychain entries too: their key has the folder and the environment in it.

API READY
