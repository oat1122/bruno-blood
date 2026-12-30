# Script diagnostics

```blood
namespace convert.js.report
pub struct Place { path: str, name: str }
pub struct Entry { place: Place, issue: convert.js.api.Issue }
pub struct Report { works: u64, stops: u64, entries: Vec<Entry> }
pub struct Frequency { command: str, uses: u64 }
pub struct Mark { line: u64, reason: str }
pub fn frequent(r: Report) -> Vec<Frequency>
pub fn clipboard(r: Report) -> str
pub fn marks(lua: str) -> Vec<Mark>
```

1. Show the `Report` from [save or turn_all](../../../collection/exchange/scripts/API.md). Show `works` scripts without issues, `stops` scripts with issues, and `entries.len()` missing commands. These are conversion counts. No script has run. Each phase counts separately, each module once.
2. Use `frequent(r)` for up to ten rows. The command is the converter's label before the first colon, or the diagnostic when it has no label. Ties keep first appearance.
3. Show entries in order. Use `place.name` with `place.path` to tell equal names apart. For a workspace the path includes the member directory. `issue.phase` is absent for modules. `issue.script` starts at zero. `issue.js_line` is relative to the original block or module, `issue.lua_line` to the whole companion file. Both start at one.
4. Show `issue.kind`, `issue.reason` and, only on screen, `issue.source`. Keep the report in memory. Never log, save or serialize it. Copy only `clipboard(r)`, which escapes line breaks in paths and reasons.
5. On opening or changing a Lua buffer, replace all warning marks with `marks(current_text)`. Each mark holds its one-based line and decoded reason. The scanner recognizes the converter's literal calls outside Lua strings and comments. Old report positions are for the original output only.

The exchange code calls `link(mut turned: convert.js.api.Turned, originals: [model.JavaScript], resolve: |str| -> Option<str>)` to resolve local modules, `compiles(lua: str) -> bool` to check a linked file and `r.add(place, scripts, move issues)` to append one file. These functions do no I/O.
