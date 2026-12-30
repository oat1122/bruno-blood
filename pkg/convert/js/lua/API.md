# JavaScript to editable Lua

```blood
fn port(source: str, rules: fn(Query) -> Decision, taken: [(str, str)] = []) -> Port
fn write(program: script.js.Program, source: str, rules: fn(Query) -> Decision, taken: [(str, str)] = []) -> Port
fn plain(q: Query) -> Decision
fn quote(text: str) -> str
fn field(name: str) -> str
fn call_text(name: str, args: [Argument]) -> str
fn unmarked(text: str) -> str
fn bare(text: str) -> str
fn is_still(p: script.js.Program, id: script.js.ExprId, getters: bool = false) -> bool
```

Call `port(source, plain)` for standard JavaScript. If you already have the tree from
`script.js.read(source)`, pass that tree and the exact same text to `write`. Both return a
`Port { lua: str, issues: Vec<Issue>, uses_js: bool, like_js: bool }`. Keep the source until import has finished.
Only the template for `uses_js` or `like_js` needs [script.ported](../../../script/API.md#scriptported).
With `like_js` nothing in the text names `js`, but its first line loads it, and that changes how fields are read.
Both templates need `script.value` for JSON null. The caller supplies application globals.
`taken` lists names that mean something to the host, each with the name that a variable of the
script gets instead. For the commands of Bruno and Postman use [convert.js.api](../api/API.md).

## J3 rules

A rule is a named Blood function. Keep it deterministic. The writer visits a script up to four
times, because it learns on the way which names change and which paths are lists.

| Query field | Meaning |
|---|---|
| `program`, `source`, `id` | Borrowed program and source, expression id of the current operation. No id in patterns |
| `form` | What is asked, see below |
| `path: [str]` | Global root followed by literal keys, including through const aliases and object patterns |
| `calls: [Call]` | Calls so far, in path order. Each has `end` (exclusive path length) and `args` |
| `base: view str` | The emitted name, the owner of a member or key, or the callee, before this rewrite |
| `receiver: view str` | What the called function belongs to, as emitted |
| `unused: bool` | The call is a statement of its own. Never set for `.Set` |
| `guarded: bool` | An error of this call is looked at: it stands in `try`, or in a function with `.Failure` |
| `getters: bool` | The script gives objects getters, so reading a field can run code of it |

| Form | Asked for | The last call holds |
|---|---|---|
| `.Name`, `.Alias` | A global, a local name that stands for a known path | - |
| `.Member` | `x.name`, `x["name"]`, a field of a pattern | - |
| `.Index` | `x[key]`. The path ends in `"[]"` | the key |
| `.Before` | A call or `new` whose arguments are not written yet | not in `calls` yet |
| `.Call`, `.New` | A call with its arguments | the arguments |
| `.Set` | `x.name = value`, `x[key] = value`, and `name = value` for a name that nobody declared | the value, or the key and the value |

An `Argument` has its original `id`, its emitted `lua`, inferred `kind`, a `spread` flag and the
`path` that rules gave it. `shape` is there for a function that can be no other one: its `length`, and
whether something may come back from it. A field of data is `open`: it may be missing, and a whole that has it may be no
table. Inspect `q.program.expr(arg.id).kind` for a literal or a function. Use
`quote` for new text. When emitting a replacement, preserve evaluation order and evaluate each
argument once. `is_still` tells whether it does not matter when an expression is evaluated. Where a
replacement would change the order of others, answer an issue.

For `expect(x).to.not.equal(y)` the last call has path `["expect","to","not","equal"]`.
The two calls end at 1 and 4. The first holds x and the second holds y. For
`const r = pm.response; const {json: read} = r; read()` the last path is
`["pm","response","json"]`. A parameter named pm hides the global. A computed key
without a known spelling ends the path. A method of something that no rule knows is asked once
as `.Call` with the path `["?", name]`. Map intermediate objects too, e.g. `pm.response` to `res`.

Return one of the following.

- `.Pass` keeps the ordinary translation. Use it on prefixes that might continue.
- `.Lua { text, kind }` emits a Lua expression, or a whole statement for `.Set`. Put parentheses
  around an infix replacement: the writer drops them where nothing needs them.
  Use `.Unknown` unless the result has a guaranteed kind. `.Json` enables JSON indexing,
  `.Optional` is a table, or nil where JavaScript has `null`, and `.Maybe` a table, or nil for `undefined`.
  `if` can test both as they are.
  `.Record` is JSON that is a table in any case, as the headers are.
  The other kinds are `.Text`, `.Number`, `.BigInt`, `.Bool`, `.List`, `.Sparse`, `.Object`,
  `.Function`, `.Null`, `.Undefined` and `.Promise`. A terminal assertion must be a call.
  The path goes on behind an `.Object` or a `.Function`. Fields of any other kind are plain data.
- `.Checked { text, sure, like_js }` is an assertion. `sure` holds the expressions that it fails for when they are
  undefined. A field of a number needs no JavaScript there, because the check fails either way, only with another text.
  Any other soft field, or `like_js`, makes the file load `js`.
- `.Root { text, kind, root }` is `.Lua` whose result starts a new path. No path with an empty root.
- `.Partial { kind, reason, root }` waits: the statement is an issue unless something behind it is known.
- `.Held { text, kind, root, reason }` is a value whose parts have other names here. A name can keep it,
  `if` can test it and `await` passes it on. Any other use is an issue.
- `.Issue { kind, reason }` rejects the enclosing statement, also as an answer to `.Before`. Do this only when no extension
  of the path could be valid. The writer calls the rule on prefixes before the full path.
- `.Arrange { args }` answers `.Before` with other arguments. `.Value` writes an expression of the
  script, `.Lua` a text, `.Table` a table without the fields that have no value. `.Function` says
  for each parameter what its path is (`roots`) and what the caller does with the result
  (`returns`): `.Nothing`, `.Value`, `.Condition` for true or false, `.Known` if it may be a held value,
  `.Failure` if the caller only looks whether it fails, as `expect(f).to.throw()` does.
  With `.Nothing` the caller also waits for the function, so an `async` one becomes a plain one.

An answer to `.Alias` with the text of `base` only tells the kind. With another text the name falls
away: every use gets that text and the declaration disappears. So answer `.Alias` only for things
that stay what they are, such as functions and whole objects of the host. A text that is the name
itself, as for `const { expect } = require("chai")`, also drops the declaration.

See `rules_tests.blood` and `hosts_tests.blood` for small hosts with one thing of every kind.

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
- `x[0].id` on a JSON value means a list and becomes `x[1].id`, as does any index behind which the script
  goes on as no character could. Then a length check on the same path uses `#`. Every other index is
  `js.get(x, 0)`, which knows lists, texts and fields named `"0"`, and every other length `js.len(x)`.
- A script that mentions `test`, `expect` or `assert` never uses `#` on such a guess: `#` is 0 for a table
  that is no list, and a check of the length would pass.
- Dense arrays and records use Lua tables. Empty lists, holes and explicit undefined entries
  need markers. The public boundary represents undefined by nil and null by the JSON singleton.
- A field read of data stays `x.y`. A number, a boolean or a text has no such field: JavaScript gives `undefined`, and Lua
  stops. A script that tests something and could tell the two apart loads `js`, by name or with the line
  `require("js") -- numbers as in JavaScript: a field is nil, long ones are rounded`. Every other script stops there.
- A number of an answer with more digits than a double holds keeps them until `js` is loaded, and `==` finds it equal to
  no plain number. The same line stands in a script that has such a number itself, or that tests `json.encode` of an answer.
- What a test or a function in it gives back is waited for with `js.await`, unless it is surely no promise.
- A `let`, `const` or class that is used before its declaration has run becomes `js.dead("name")`, which raises, where the
  text shows that nothing can have run it. In a function that is called too early it is nil.
- An error of Lua is a text. `js.try` and promises hand it to a handler as a `js.Error`. A text that the
  script threw itself stays a text.
- A callback loses its `return` only where nobody can use the result: a statement `x.forEach(…)`, in a script
  that makes no `forEach` of its own.
- A function gets a receiver (`js.fn(function(__this) … end, true, …)`) only if its own body reads `this`.
- A synchronous application call can lose its await. The runtime queues promise callbacks and
  timers. A direct delay with no earlier queue becomes `bru.sleep(ms)`.
- Leading and trailing comments follow their statements. Block comments lose the stars of their
  lines. Interior comments without a statement anchor move immediately above the statement.
  Hoisted functions can move with their comments.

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
`hosts_tests.blood` holds what each answer of a rule does to a script.
`corpus_tests.blood` compiles the eight recorded probe scripts, request and inherited
scripts from Bruno's BRU and YAML fixtures, and their seven library files. The original
server source is outside that set. No fixture is sent or executed as JavaScript.
`golden_tests.blood` contains the twenty editable texts. `stress_tests.blood` builds
32 expressions per seed and exercises 10,000 bindings, captures, comments and 1 MiB input.
