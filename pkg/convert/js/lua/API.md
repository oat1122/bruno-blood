# JavaScript to editable Lua

```blood
fn port(source: str, rules: fn(Query) -> Decision) -> Port
fn write(program: script.js.Program, source: str, rules: fn(Query) -> Decision) -> Port
fn plain(q: Query) -> Decision
fn quote(text: str) -> str
```

Call `port(source, plain)` for standard JavaScript. If you already have the tree from
`script.js.read(source)`, pass that tree and the exact same text to `write`. Both return a
`Port { lua: str, issues: Vec<Issue>, uses_js: bool }`. Keep the source until import has finished.
Only the template for `uses_js` needs [script.ported](../../../script/API.md#scriptported).
Both templates need `script.value` for JSON null. The caller supplies application globals.

## J3 rules

A rule is a named Blood function. Keep it deterministic. The writer can visit a script twice
when it learns that a JSON path with a length check is indexed later.

| Query field | Meaning |
|---|---|
| `program`, `source`, `id` | Borrowed program and source, expression id of the current operation |
| `form` | `.Name`, `.Member`, `.Call` or `.New` |
| `path: [str]` | Global root followed by literal keys, including through const aliases and object patterns |
| `calls: [Call]` | Calls so far, in path order. Each has `end` (exclusive path length) and `args` |
| `base: view str` | The emitted name, member's receiver, or callee, before this rewrite |

An `Argument` has its original `id`, its emitted `lua`, inferred `kind` and a `spread` flag.
Inspect `q.program.expr(arg.id).kind` for a literal or a function. Use `quote` for new text.
When emitting a replacement, preserve evaluation order and evaluate each argument once.

For `expect(x).to.not.equal(y)` the last call has path `["expect","to","not","equal"]`.
The two calls end at 1 and 4. The first holds x and the second holds y. For
`const r = pm.response; const {json: read} = r; read()` the last path is
`["pm","response","json"]`. A parameter named pm hides the global. A computed key
without a known spelling ends the path. Local aliases still have an initializer in Lua.
Map intermediate objects too, e.g. `pm.response` to `res`.

Return one of the following.

- `.Pass` keeps the ordinary translation. Use it on prefixes that might continue.
- `.Lua { text, kind }` emits a Lua expression. Parenthesize an infix replacement.
  Use `.Unknown` unless the result has a guaranteed kind. `.Json` enables JSON indexing.
  The other kinds are `.Text`, `.Number`, `.BigInt`, `.Bool`, `.List`, `.Sparse`, `.Object`,
  `.Function`, `.Null`, `.Undefined` and `.Promise`. A terminal assertion must be a call.
- `.Issue { kind, reason }` rejects the enclosing statement. Do this only when no extension
  of the path could be valid. The writer calls the rule on prefixes before the full path.

See `rules_tests.blood` for a small Bruno, Postman and expectation mapping.
It belongs to tests. J3 supplies the real rule table.

## J4 diagnostics

Each `Issue { kind, reason, js_line, lua_line, source }` contains the original statement,
its one-based starting line and the one-based line of the failing `js.missing(reason)`.
The source may contain sensitive values. Keep it out of telemetry. `syntax` uses the whole
text with the offending line and column. Other kinds include `module`, `dynamic`, `unicode`,
`unsupported`, `generator`, `depth`, `lua` and the kinds returned by rules.
Treat every issue as requiring review even when the statement is unreachable.

The writer compile-checks the result. If the Lua compiler refuses the whole chunk it keeps
the source as comments and reports `lua`. The comments can themselves exceed the 1 MiB
engine limit. In that case keep the report and source and withhold execution.
No issues means the code compiled. Host functions and modules can still be unavailable at run time.

## Translation choices

- Lua locals retain ordinary names. Reserved names get a `_js_` prefix and non-ASCII
  characters get their scalar numbers. The 49th binding in a scope starts a locals table.
- A literal numeric index on a JSON value means a list. Index 0 becomes 1, and a length
  check on the same path can use `#`. This keeps common response scripts short.
  Numeric string keys and dynamic keys use the runtime. Object key `"0"` needs quotes.
- Dense arrays and records use Lua tables. Empty lists, holes and explicit undefined entries
  need markers. The public boundary represents undefined by nil and null by the JSON singleton.
- A synchronous application call can lose its await. The runtime queues promise callbacks and
  timers. A direct delay with no earlier queue becomes `bru.sleep(ms)`.
- Leading and trailing comments follow their statements. Interior comments without a statement
  anchor move immediately above the statement. Hoisted functions can move with their comments.

## Bounds

The writer rejects ES modules, dynamic evaluation, with, debugger, new.target, class static
blocks and unsupported yield positions. Generator continuations cover sequential yield
statements and declarations initialized by yield. The writer bounds recursive emission at
about 80 levels and uses up to 48 async or generator continuations. Full ECMAScript reflection,
private-field enforcement, prototype descriptors, and suspension at arbitrary points in
an async function are outside this implementation. Lone surrogate escapes can be recovered
from the source unless the same literal includes U+FFFD. The writer issues `unicode` then. See [differences](../../../../docs/differences.md).

## Evidence

`reference_tests.blood` reads all 169 cases and 9,320 operator rows. It snapshots each
out call, preserving special numbers, holes and undefined. There is no exception table.
`corpus_tests.blood` compiles the eight recorded probe scripts, request and inherited
scripts from Bruno's BRU and YAML fixtures, and their seven library files. The original
server source is outside that set. No fixture is sent or executed as JavaScript.
`golden_tests.blood` contains the twenty editable texts. `stress_tests.blood` builds
32 expressions per seed and exercises 10,000 bindings, captures, comments and 1 MiB input.
