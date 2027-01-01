# `collection` and `store.disk`: reading, writing and opening files

The format is `docs/format.md`, the types are `pkg/model/API.md`.

## `store.disk`

```blood
pub bundle Disk = { LibSystem, Renames.Mac, Volume }               // the real disk
pub layer Volume: model.contract.Files needs { std.sys.Fs, Trash, Renames }
pub layer Journal(folder: str): model.contract.Files needs { model.contract.Files }   // keeps plans in a folder of the app
pub shareable service Renames                                      // calls of macOS that pass through no link; tests put layers over it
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

- Below a folder that was entered nothing goes through a link, also when a folder turns into one at that very moment. A path
  with `..` in it is refused.
- When another program writes at the same moment as `replace` or `remove`, its text stays in the file and the call fails
  with `Changed`. If it cannot be put back, the error says which hidden file beside it has that text.
- A plan has a name that no other one ever gets, and its file is locked while a window works on it. `claim` answers `false`
  then, so a window that opens the collection leaves such a change alone. The system drops the lock when the app ends.
- `follow` tells a plan what its first steps made and where the next ones begin, and `done` after each of those adds a line to
  its file: the inode, size and times of what the step put there. That is the only sign that the app did a step, as the same
  text or name may be from anybody. Before a step is undone its line says `undoing`. `follow` always writes, unless there is
  no note at all, so it also shows whether the plan can be written.
- `expect` ties a path to a thing as it was seen. What is moved or deleted from there gets a name first that nobody else knows,
  is looked at, and goes back if it is not that thing. What goes to the Trash is looked at right before. With `strict`,
  `move_to` never looks first and then renames, so it fails on a volume without exclusive renames. On a volume that does
  not keep the inode of a file it never is that thing.
- `supersede` puts a new file at a path. The file that `expect` told of goes to the Trash as it is, and any other stays and
  makes this fail. `trash` and `supersede` change nothing when there is no Trash, nor does `supersede` on a volume without
  exclusive renames.
- `forget` deletes the plan file that is locked, never one that another program put at its path.
- After `gather(plan, folder)`, what is made in `folder` or moved out of it only lasts from the next `secure(plan)` on, so
  many new files wait for the disk once and not each.

Tests use `model.contract.Files.Fake`.

## `collection.open`

```blood
pub struct Tree { folder: str, name: str, problem: Option<model.Problem>, items: Vec<model.Item>,
                  environments: Vec<EnvironmentItem>, links: Vec<str>, left: Vec<Leftover>, read: u64 }
pub struct EnvironmentItem { name: str, path: str, problem: Option<model.Problem> }
pub enum Fate { Kept, Trashed, Replaced, Settled }
pub struct Leftover { path: str, fate: Fate, error: Option<model.contract.FileError> }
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
- `left` is what became of a change that was cut off: every path that `collection.edit.open` changed, or is unsure about. With
  an `error` the disk refused, and the next opening tries again; then the tree has a `problem` too. Without one it is told
  once: `Kept` is not as the app noted it, so the app left it and went no further, `Trashed` is in the Trash now, `Replaced`
  has the new version and the old one is in the Trash, and `Settled` was moved or written to that path. Show all of them.
- `secret_names` fails when any file cannot be read, because a name in it could be given away. Then store no secret. It also
  looks at what the collection ignores, but not into hidden folders and `node_modules`.
- `items` are top to bottom as on screen; a folder is followed by what is in it. `item.path` is relative to `folder`.
- To look again, pass the old `tree.items` as `before`: what is still there keeps its id.
- A broken file is an item with a `problem`. `scan` fails only when the collection folder itself cannot be read.
- `dotenv(text)` gives the values of a `.env` file as secrets. Of a name that is there twice the last one counts.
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
pub fn drop_secrets(mut document: Document) -> Vec<str>
pub struct NewSecret { name: str, value: model.Secret }
pub fn take_secrets(mut document: Document, base: str, taken: Vec<str>) -> Vec<NewSecret>
pub fn secrets_in(bytes: [u8]) -> Vec<str>
pub fn may_hold_secret(text: str) -> bool
```

- `write` gives the text of the file and touches no disk. After the text is on disk, `settle` makes the document belong to it.
- Start a new request with `blank_request`, so GraphQL starts as POST with a GraphQL body.
- `write` refuses a document with an `Unsaved` secret: put it in the Keychain first and make the field `Stored(name)`.
  In an environment that name must be the name of the variable, or nothing is written.
- `take_secrets` leaves a password that is typed over the name it has in the file, so nobody who has the file from Git needs
  to type it again. It gets a new name when another secret of the document has that one, or when it is in `taken`. A new
  name is one that is nowhere in the document or its file. The same document and `taken` always give the same names.
- A name missing in the file is empty in the document; show the file name then, as `Tree` does.
- `take_more_secrets` is `take_secrets` for many documents in a row: one set of names goes from call to call.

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
pub fn replace_then(files: Vec<Replacement>, last: () -> bool) -> (u64, Option<Error>) needs { model.contract.Files }
pub fn obstacle(files: Vec<Replacement>) -> Option<Error> needs { model.contract.Files }
pub fn create(folder: str, mut document: collection.format.Document) -> str needs { model.contract.Files } fails { Error }
pub fn place_for(folder: str, document: collection.format.Document) -> str needs { model.contract.Files } fails { Error }
pub fn create_at(path: str, mut document: collection.format.Document, fill: (str) -> Result<(), Error>)
    needs { model.contract.Files } fails { Error }
pub fn rename(path: str, name: str, file: str) -> str needs { model.contract.Files } fails { Error }
pub fn move_into(path: str, folder: str) -> str needs { model.contract.Files } fails { Error }
pub fn reorder(root: str, order: Vec<model.Item>, at: u64) -> Vec<model.Seq> needs { model.contract.Files } fails { Error }
pub struct Duplicate { path: str, secrets: Vec<collection.format.SecretCopy> }
pub fn duplicate(path: str, name: str, taken: Vec<str>) -> Duplicate needs { model.contract.Files } fails { Error }
pub fn duplicate_bare(path: str, name: str) -> Duplicate needs { model.contract.Files } fails { Error }
pub fn delete(path: str) needs { model.contract.Files } fails { Error }
pub fn clear_drafts(folder: str) -> Vec<collection.open.Leftover> needs { model.contract.Files }
pub fn file_name(name: str) -> str
```

- Paths are absolute: a `.api`, `.lua` or `.js` file, or a folder. The `.lua` of a request goes along everywhere.
- Every function does all of its change or nothing. When the app dies in between, `open` undoes it the next time, or finishes
  it when something was replaced or deleted already: the app keeps no old text, as that could be a password. It does so in
  the folder itself, wherever that is reached from, and never in another one that has its path since.
- A change with 16 or more new files, and nothing moved or deleted, makes those first, whatever their place in the list.
  They wait in a hidden `.draft-` folder until then.
- `create_at` is `create` for a collection with content, at the path that `place_for` answered. `fill` gets the folder under a
  hidden name. In between, ask the Keychain what it has for that path: an older collection there may have left something.
  When another program takes the path meanwhile, `create_at` fails and nothing stays behind.
- `open` deletes nothing and writes over nothing: what must leave its place goes to the Trash as it is, and without a Trash
  that step waits. It puts a change right only when the disk is as the plan has it at every step, also at the paths where
  something is still to go, and when the plan can be written. Otherwise all of the change stays as it is. If the disk is not
  so, that is told once, for each path where something else is, or from which something is gone, and the plan goes. If another program comes in between two steps, `open` stops there.
- `left` has what this very opening did or left, and nothing that was done before it. When the folder cannot be read after
  that, `open` answers a tree without items that has a `problem` and `left`, and it only fails when `left` is empty.
- What this cannot do: when the app dies after `open` has changed something and before anybody saw `left`, nobody hears of
  that change; what was taken away is in the Trash. A plan that can neither be written nor deleted is told of at every
  opening. On a volume without exclusive renames, such as FAT and exFAT, no move, no new file and no save over a file that is
  there can go on: all files stay, and every opening says so. If the disk gets full or the app dies right when the note of a
  step that goes back is written, that note may be lost, and then the change stays as it is. If it was a save that was being
  taken back, new text of a script that only the plan had is lost with it.
- When the app dies in `open` between putting the old file in the Trash and naming the new one, the path is empty. The new
  text is then only in a hidden file beside it, `.blood-tmp-` in its name. The next opening tells of the path as `Kept`, but
  not of that hidden file, and the plan goes. A death shortly before that leaves such a file too, as a copy.
- `clear_drafts(folder)` puts new collections in the Trash that never got their name, and answers which. `create` and
  `create_at` leave them, as they have nobody to tell. An import calls this when it is whole, because one that fails has no
  report. `open` does it for its own folder.
- `Changed` means another program made, changed or deleted the file since it was read. Nothing was written; ask the user.
- A password that belongs to a file is replaced in the `last` of `replace_then`: when the Keychain refuses it, the files go
  back and the answer is `(0, .None)`. `obstacle` says beforehand what would stop them.
- `composed(names)` spells names in one way (NFC), to compare what macOS gives with what a file says.
- `create` picks a free file name from the name in the document and answers the new path.
- Before `rename` or `reorder`, save an open document; after it, load the document again.
- `duplicate` refuses to copy a password in clear, and a file that cannot be read as a whole and has any word in it that goes
  with passwords.
- `duplicate_bare` is for when the names in the Keychain are not known. The copy has no secret, and no variable that was one.
- `duplicate` answers the secrets to copy in the Keychain. After renaming an environment, or moving something to another
  collection, the caller must move the Keychain entries too: their key has the folder and the environment in it.

API READY
