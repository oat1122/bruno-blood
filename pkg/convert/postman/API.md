# Read what Postman exports

```blood
namespace convert.postman
pub fn read(text: str, mut ids: model.Ids) -> Read fails { model.Problem }
pub fn read_environment(text: str, mut ids: model.Ids) -> ReadEnvironment fails { model.Problem }
pub struct Read { collection: model.Collection, entries: Vec<Entry>, warnings: Vec<Warning> }
pub struct Entry { document: convert.bru.Document, parent: model.Id }
pub struct ReadEnvironment { environment: model.Environment, warnings: Vec<Warning> }
pub struct Warning { place: str, problem: model.Problem }
pub fn joined(folder: str, name: str) -> str
pub fn shown(name: str) -> str

namespace collection.exchange.postman
pub fn read(path: str, mut ids: model.Ids) -> collection.exchange.bruno.Import
    needs { model.contract.Files } fails { model.Problem }
```

`read` takes a collection of version 2.0, 2.1 or 3; `read_environment` an environment or the globals. Anything else is a
problem that says what the text is. `entries` are folders and requests in the order of the file, a folder before what is in
it, and `parent` is `Id.none()` directly in the collection.

- A warning names the place, `Folder / Request`, and the field, once for each place, with names cut after 80 characters
  (`shown`), and never repeats a value. After 10,000 of them the rest is left out, and the last one says so.
- Scripts are in `Script.javascript`, letter for letter, one for each moment. Nothing here runs or translates them.
- A password, token, key or secret is `Unsaved`, for the Keychain; one in a sign-in that is only `{{name}}` stays as it is. A
  variable that is secret in Postman stays secret, also without a value. Kinds of sign-in that are not in use are kept too.
- `Authorization: Bearer` or `Basic`, else `name:password@` in the address, becomes the sign-in of a request that has none. What
  else looks like one, or is secret in Postman, stays as text with a warning; saved responses and unused sign-ins lose it.
- The address counts where its rows say something else. Rows and bodies that are off stay off.
- A request without a method and a thing of an unknown kind are left out with a warning; the rest is still read.
- About 500 folders can be inside each other. The text is untrusted.

`collection.exchange.postman.read` gives what `collection.exchange.save` writes. It takes files up to 128 MiB and gives
every request a path that macOS, Windows and Linux accept. The path of an issue is that of the file, then the place.

`sh compat/postman.sh` compares the results with those of Bruno; `compat/postman/differences.md` explains what differs.

API READY

## Write

```blood
namespace convert.postman
pub struct Whole { collection: model.Collection, entries: Vec<Entry> = [] }
pub struct Written { text: str, warnings: Vec<Warning> }
pub fn write(whole: Whole) -> Written

namespace collection.exchange.postman
pub fn write(folder: str, to: str, replace: bool = false) -> Vec<collection.exchange.bruno.Issue>
    needs { model.contract.Files } fails { model.Problem }
```

Pass the collection and entries from `read` with their parent IDs intact. The writer orders siblings
with `model.Item.order` and emits Collection v2.1 JSON. Its UUID is derived from the exported bytes
with the ID zeroed. Changing an ID in memory or a hidden value does not change the file.

Stored and unsaved credentials, secret variables and recognizable literal sign-ins are blank.
A `PlainSecret` warning identifies each redaction. The writer never opens the Keychain, reads a
referenced file or runs a script. JavaScript stays verbatim. Post-response code and JavaScript
tests share Postman's test event. One warning counts omitted Lua files. Other warnings identify
unsupported requests and settings by place. Check free text such as scripts and bodies before sharing.

The file API reads the saved collection at an absolute folder path, including adjacent Lua files.
It creates a new file at the absolute destination only after reading the collection successfully.
An unreadable document or a disk error fails the call, and so does an existing destination unless `replace` is set, for a
person who agreed to lose that file. Show the returned
issues even when the file was created. Environments are separate from a collection export.

Run `sh compat/postman-write.sh` for the recorded writer and round trips. W3 in
`docs/differences.md` describes the differences.
