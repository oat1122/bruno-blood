# Keep a collection in step with an OpenAPI description

```blood
namespace collection.exchange.sync

pub struct Place { folder: str, memory: store.disk.Shelf }

pub fn watch(at: Place) -> Watch needs { model.contract.Files } fails { Error }
pub struct Watch { standing: Standing, shown: str, source: Option<convert.openapi.sync.Source>, location: str, check: Check }
pub enum Standing { NoSource, Pending, Approved, Dismissed }
pub struct Check { auto: bool = true, every: u32 = 5 }
pub fn approve(at: Place, shown: str, check: Check) needs { model.contract.Files } fails { Error }
pub fn dismiss(at: Place, shown: str) needs { model.contract.Files } fails { Error }

pub fn configure(at: Place, shown: str, settings: Settings) needs { model.contract.Files } fails { Error }
pub struct Settings {
    source: str
    group: model.OpenapiGroup = .Tags
    auth: model.OpenapiAuth = .Request
    name_from: model.OpenapiName = .Summary
    check: Check = Check {}
    start: Option<Start> = .None
}
pub struct Start { text: str, date: str }
pub fn disconnect(at: Place) needs { model.contract.Files } fails { Error }
pub fn forget(at: Place) needs { model.contract.Files } fails { Error }

pub fn open(at: Place) -> Opened needs { model.contract.Files, std.tasks.Tasks } fails { Error }
pub struct Opened { config: model.OpenapiSync, broken: Vec<Broken>, has_text: bool, is_current: bool }
pub fn compare(o: Opened, now: Option<str>) -> Compared fails { Error }
pub struct Compared { result: convert.openapi.sync.Comparison }
pub fn apply(at: Place, o: Opened, mut c: Compared, decision: Decision) -> Applied needs { model.contract.Files, std.tasks.Tasks } fails { Error }
pub struct Decision { mode: convert.openapi.sync.Mode, choices: Vec<convert.openapi.sync.Choice> = [], date: str }
pub struct Applied { changed, created, removed, left: Vec<str>, is_remembered: bool }

pub enum Error { Changed(Vec<str>), Undecided { rows: Vec<u64>, wrong: Vec<u64> }, Refused(model.Problem), Disk(model.contract.FileError), Edit(collection.edit.Error) }
```

`folder` is the absolute path of the collection without `/` at the end. `memory` is a shelf in the data of the app, never in a
collection: it holds the answer about the source and the description of the last sync, for this computer only.

## Step by step for the page

1. **Ask `watch`** when the page opens, and again right before every fetch.
   - `NoSource`: show the form to connect. Save it with `configure(at, "", settings)`. The person typed the source, so it is approved.
   - `Pending`: show `shown`, `source.host` and, when `source.is_private`, that this is a computer in the local network; for a file
     show `location`. Buttons for `approve(at, w.shown, check)` and `dismiss(at, w.shown)`. When `source` is `None` it cannot be
     approved: ask for another one. Fetch nothing.
   - `Dismissed`: a quiet line with a way back to the question. Fetch nothing.
   - `Approved`: go on. With `check.auto` fetch again every `check.every` minutes.
2. **`open`** off the main thread. Show `broken`: those files are not compared, and their endpoints may look new. When `has_text` is
   false say that nobody knows who changed what; when only `is_current` is false, that somebody else synced since.
3. **Show at once** what the person changed: `compare(o, .None)`, which needs no fetch. It fails when `has_text` is false.
4. **Fetch** `location` as below and call `compare(o, .Some(text))`. When `result.sign == config.spec_hash` the description is the one
   of the last sync.
5. **Show the rows** by state. A `Both` and a `Gone` need an answer before the button works. Show each difference with `text`, and
   before and after with `convert.openapi.sync.result(mut c.result, row, choice)`, the file being `Keep`.
6. **`apply`** with the mode, one choice for each row and the time now. Then `open` again. Show the paths of `removed` as being in the
   Trash, `left` as those that could not go there, and when `is_remembered` is false that the next comparison starts from the older one.
   With something `left` it always is: only the older description knows those requests, so they show as `Gone` again and can be tried
   again. `is_current` is false until then.

To give requests back what the description of the last sync says, apply the comparison of step 3 with `Restore` or `Reset` for the
rows that were picked, `Take` for `Missing` and `Remove` for `Own`. That does not change the date of the last sync.

After an import call `configure(at, "", Settings { source, start: .Some(...) })` with the text that it was made from. When a collection is
removed from the app call `forget`.

## States of the page

| State | From |
|---|---|
| not connected | `watch` is `NoSource` |
| waiting for approval, dismissed | `watch` is `Pending`, `Dismissed` |
| reading, fetching | between the calls |
| fetch refused | the fetcher |
| not an OpenAPI 3 description, too large | `compare` fails with `Refused(p)`; `p.detail` is for the person |
| nothing to do | all rows are `Same`, `Here` or `Own` |
| changes, conflicts | the other rows |
| files changed meanwhile | `apply` fails with `Changed(paths)`; nothing was written, so `open` and `compare` again |
| no answer yet | `apply` fails with `Undecided`; `rows` have none, `wrong` have one that does not fit |
| the disk refused | `Disk` or `Edit`; nothing was written |
| done | `Applied` |

## What the fetcher has to do

- Call `watch` first and fetch only when it is `Approved`, and only its `location`. If not: "This sync source isn't approved on this
  computer yet. Review it in the OpenAPI Sync tab."
- An address: `GET` with `Cache-Control: no-cache, no-store, must-revalidate`, `Pragma: no-cache`, a query `_=<milliseconds now>`, 30
  seconds for all of it, and the proxy and certificates of the app. Send no cookies, no sign-in and no variables of the collection.
- Redirects: at most 5, only to `http` or `https`, never from `https` to `http`. When the host of the next address
  (`convert.openapi.sync.source(next).host`) is another one, stop and tell the person that host: approval is for the one that was shown.
- Stop reading at 64 MiB after unpacking. The text must be UTF-8.
- A file: a regular file up to the same size, read once. `NetworkShare` opens a connection to `host`, so it needs approval like an address.
- Never keep a text that `compare` refused.

## What is safe

All files of a sync, `collection.api` with the date and the fingerprint among them, are written in one journal of `collection.edit`: all or
none, also when the app stops in the middle. What is removed goes to the Trash right after that. If the app stops in between, the
requests that should go are still there and the next comparison shows them as `Gone` again, because the description is remembered
last. While nothing is in the Trash yet a refusal takes all writes back; later ones are in `left`, and come back the same way.

Every HTTP and GraphQL request that was compared has to be as it was, also one that stays, and so have the files beside it with the same name:
`.lua` and `.js` by their content, others by size, time and identity. So has `collection.api`. A request file that came or went counts too.
Otherwise nothing is written, in any mode, and all of them are told as `Changed`, each by the path of its request. The check reads all
requests once more, right before the first write. A program that writes a file which the sync does not touch after that check is not noticed;
one that is written or removed is checked again at that moment. A new file never takes the name of another one: it gets
`-2`. The names of tags become folder names that are safe; `environments`, `node_modules` and the like go beside `collection.api`.
