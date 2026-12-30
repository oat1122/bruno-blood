# Import and turn again

```blood
namespace collection.exchange
pub fn save(move from: collection.exchange.bruno.Import, parent: str,
    origin: Option<convert.js.api.Origin> = .Some(.Bruno)) -> Saved
    needs { model.contract.Files, model.contract.Secrets } fails { collection.edit.Error }

namespace collection.exchange.scripts
pub enum State { Never, Untouched, Edited, Outdated, Collision }
pub enum Action { Keep, Turn, Replace }
pub struct Row { place: convert.js.report.Place, state: State, protected: bool,
                 origin: convert.js.api.Origin, action: Action }
pub struct Survey { rows: Vec<Row>, ... }
pub fn survey(folder: str, fallback: convert.js.api.Origin = .Bruno) -> Survey
    needs { model.contract.Files, std.tasks.Tasks } fails { collection.edit.Error }
pub fn turn_all(folder: str, move choices: Survey) -> convert.js.report.Report
    needs { model.contract.Files } fails { collection.edit.Error }
```

## Import

1. In `desktop.catalog.brought`, keep the recognized kind through `keep_import`. The readers return the same Import type without a format tag. Pass `.Some(.Postman)` as the third argument of `save` for Postman. Use the default for Bruno folders, bundles and Insomnia. Insomnia hands over raw JavaScript. Plain language constructs turn, unsupported globals such as `insomnia` produce issues. `.None` keeps only the originals for the comparison benchmark.
2. Continue to use `workspace.bring` for a workspace. Its result combines the script reports from successful members. The hooks `during` and `include_member` are internal to saving and bringing.
3. Present `saved.report` as usual and `saved.scripts` as a separate [script report](../../../convert/js/report/API.md). Import keeps the collection untrusted. The draft already includes the original blocks, modules and generated files when it becomes visible.

## Turn again

1. On the file worker use the app's `store.disk.Disk` with `store.disk.Journal` and Trash. Call `collection.edit.open` on opening, including after an interruption. Show `tree.left` and resolve any unfinished recovery before continuing.
2. Save open edits first. Call `survey(folder)` on the absolute collection path. Pass `.Postman` as fallback for old Postman collections without history. Keep the complete returned object in memory. Display its rows in order, changing only `rows[i].action`.
3. Show the original path and its companion with the last extension changed to `.lua`. The states below and the separate `protected` flag describe what is on disk.
4. On confirmation call `turn_all(folder, move choices)` once. Present the returned report and reload the changed buffers. On `.Changed(path)` name the changed file, discard the survey and rescan. On any error show it and reopen before retrying. Cancel simply drops the survey.

| State | Meaning | Choice |
|---|---|---|
| Never | No record for this path | Turn unless Lua already exists |
| Untouched | Both hashes match | Turn |
| Edited | Lua changed or disappeared | Keep by default |
| Outdated | JavaScript changed, possibly Lua too | Check protected before offering Turn |
| Collision | A request or directory owns the module destination | Keep only |

`Keep` excludes a row. `Turn` refuses a protected file, including an existing empty file with no record. Set `Replace` only after explicit approval for that row. The app checks the exact old source, destination and history before writing the batch via `collection.edit.replace`.

The hidden `.script-turns.json` holds relative source paths, SHA-256 fingerprints of JavaScript and Lua and the origin. It contains no statements. Losing it makes existing Lua protected again. Local resolution consults the reader's inventory of regular `.js` files, never the disk path in a script. It handles case and directory indexes, turns modules once even in a cycle and leaves conflicts to the person. The Bruno reader excludes links and ignored paths. The existing sidebar may still flag a retained `.js` as unconverted. Use the survey for its actual state.
