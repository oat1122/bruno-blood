# Scripts of Bruno and Postman as our `.lua` files

```blood
pub enum Origin { Bruno, Postman }
pub struct Turned { lua: str = "", issues: Vec<Issue> = [] }
pub struct Issue { phase: Option<model.ScriptPhase>, script: u64, kind: str, reason: str, js_line: u64, lua_line: u64, source: str }

/// The scripts of one request, folder or collection as one file.
pub fn turn(scripts: [model.JavaScript], origin: Origin) -> Turned
/// A file that a script loads with `require("./lib/x.js")` as a module.
pub fn turn_file(code: str) -> Turned
/// The rules alone, for `convert.js.lua.port`.
pub fn bruno(q: convert.js.lua.Query) -> convert.js.lua.Decision
pub fn postman(q: convert.js.lua.Query) -> convert.js.lua.Decision
```

`turn` never fails. What cannot be turned stays in the file as a comment, followed by
`js.missing("reason")`, which stops the script there with that reason. The rest is turned.

## For the import (J4)

- Give `turn` the whole `model.Script.javascript` of one request, folder or collection. Its `lua` is
  `model.Script.lua`, the whole text of the `.lua` file of the same name. Empty means no file.
- Show every issue. `phase` and `js_line` lead to the place in the old script, `script` is its position in the
  list that you gave, `lua_line` the line of `js.missing` in the new file (warning mark). Lines start at one.
  `source` is the statement as it was. It can hold passwords and tokens: show it, never send it anywhere.
- `reason` is a sentence for a person: `pm.visualizer: there is no page to draw on here. Print the values, …`.
- Local files (`model.ScriptFile`): `require("./lib/sign.js")` in a request, folder or collection script becomes `require("lib/sign")` (resolved from the collection root, as in Bruno; a root file colliding with a built-in library becomes `"hash.lua"`). Inside a module file turned with `turn_file`, `require("./constants.js")` stays `require("./constants")` relative to that module. Turn the file itself with `turn_file` and write it to the same place with the ending `.lua`. `turn_file` uses the rules of Bruno: Postman has no files. A JSON file cannot be loaded and is an issue.
- The modules in [LIBRARIES.md](LIBRARIES.md) and `js` load only where a script needs them.
- A turned file can be read again and again. Do not turn a file that is Lua already.

| `kind` | What it is about |
|---|---|
| `api` | A command of the host that is not here, or not in this form |
| `global` | A name that nobody declares |
| `module` | `require` of something that is not here |
| `library` | A function of a known library that is not here |
| `assertion` | Words of chai that `script.expect` does not have |
| `limit` | A file that is longer than the engine takes. Nothing of the script stands in it |
| `syntax`, `dynamic`, `unicode`, `unsupported`, `generator`, `depth`, `lua` | [The language itself](../lua/API.md#j4-diagnostics) |

## Where the scripts come from

| `model.ScriptPhase` | Function | Bruno `.bru` | Bruno `.yml` | Postman `event[].listen` |
|---|---|---|---|---|
| `PreRequest` | `pre_request` | `script:pre-request` | `before-request` | `prerequest` |
| `PostResponse` | `post_response` | `script:post-response` | `after-response` | `test` |
| `Tests` | `tests` | `tests` | `tests` | - |
| `BeforeCallStart` | `before_call_start` | `script:grpc:before-call-start` | `grpc:before-call-start` | - |
| `BeforeMessageSend` | `before_message_send` | `script:grpc:before-message-send` | `grpc:before-message-send` | - |
| `AfterMessageReceive` | `after_message_receive` | `script:grpc:after-message-receive` | `grpc:after-message-receive` | - |
| `AfterCallEnd` | `after_call_end` | `script:grpc:after-call-end` | `grpc:after-call-end` | - |

The first three exist for requests, folders (`folder.lua`) and collections (`collection.lua`) alike.
The others belong to gRPC requests of Bruno only. Several scripts of one phase run one after the other, as `part1`, `part2`.

## How it works

`turn.blood` puts a file together, `loads.blood` adds its `require` lines, `spares.blood` renames what would hide a name of ours.
A rule file answers one part of a script. Most hold a table `(what the script says, what it becomes, kind of the result)`,
explained in `table.blood`. A key starts at the global name, `()` is a call, `[]` an index, `=` a write.
Names with `@` stand for what a script holds: `@reply` is an answer of `bru.sendRequest`, `@answer` the same in Postman.

| To change | Look into |
|---|---|
| a command of Bruno | `hosts.blood`, `lists.blood` for `headerList`, cookies and messages, `cookies.blood` for the jar |
| a command of Postman | `postman.blood`, then `response.blood`, `send.blood`, `answers.blood`, `later.blood` for `.then()` |
| an assertion | `words.blood`, then `expect.blood`, `assert.blood`, `response.blood` for `pm.response.to`, `operands.blood` for its arguments, `sure.blood` for what fails without a value |
| `tests["name"]`, another value for a name of the host | `results.blood` |
| a variable that gets `undefined` | `unset.blood` |
| a library | `modules.blood`, then `digests.blood`, `bytes.blood`, `schemas.blood`, `lodash.blood`, `fakes.blood` |
| a global of the language's host | `globals.blood`, `plain.blood` |
| `test`, `pm.test` and functions that a host calls | `cases.blood`, `callbacks.blood` |
| the order in which arguments are evaluated | `order.blood` |

No check may pass that fails in Bruno or Postman. Where a rule cannot be exact, it answers with an issue. `kinds_tests.blood`
runs usual checks against twelve kinds of answers and says which of them pass.

A new row needs a row in the test table of the same subject: JavaScript, the exact Lua, and what it does where the module exists.
Where only the result counts, `check_ends` in `rows_tests.blood` takes scripts, and says which pass, which fail and which stay an issue.
`corpus_tests.blood` turns every script of the samples and counts. `golden_tests.blood` holds usual scripts whole.
