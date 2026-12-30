# GraphQL

Use `request.graphql` for everything about a query that needs no server: read a schema, compare a query with it, offer names, and put fields in with a tick. Sending a query is the work of `request.send` like for any other request. Nothing here needs a service.

```blood
read(text: str) -> Schema fails model.Problem            // SDL, or the JSON of an introspection
read_answer(text: str) -> Schema fails model.Problem     // the answer of a server
schema_part(text: str) -> str                            // what is kept of such an answer
Schema.stamp(s: Schema) -> u64                           // differs when the schema does
question(job: request.send.Job) -> request.send.Job      // the same server, asked for its schema
outline(text: str) -> Outline
check(schema: Schema, text: str) -> Vec<Fault>
offers(schema: Schema, text: str, at: u64) -> Offers
ticked(schema, query, variables, at, word, path) -> Result<Change, Refusal>
ticked_argument(schema, query, variables, at, word, path, name) -> Result<Change, Refusal>
toggled(...), toggled_argument(...) -> Option<Change>     // the same without the reason
tidied(text: str) -> Result<str, u64>
```

## One line

- All places are bytes in the text. `Span` is half open.
- `read` takes a file. A file with queries in it, one without a type, and a type that is there twice are problems. An `extend type` may come before its type. `Problem.line` is 0 when no line is to blame. `read_answer` quotes the errors of the server when there is no schema in the answer.
- `question` keeps the address, method of sign-in, headers and settings of the request, and drops its captures, assertions and scripts. An `Accept` of the person, a folder or the collection stays; without one it is `application/json`. It never opens a browser: a request with OAuth 2.0 and without a token fails with `SignIn` before it connects (`request.send.Job.own_question`). `Sends.veil(id)` has the secrets of that send.
- `schema_part` keeps `{"__schema": …}` of an answer and nothing else of it. SDL stays as it is. `read` takes both, and the whole answer that older versions kept.
- `outline` reads as far as it can. `broken` has the first place that makes no sense, an empty span behind the last word when something is missing at the end; the operations before it are there. `Outline.at(place)` is the operation that holds a caret. A fragment is an operation with the word `fragment`.
- `check` gives at most 50 faults in the order of the text. A `Fault` has the words that it is about: `word` is the one in the text, `of` its owner, `meant` a name that is close to it or, for `Syntax`, what belongs there. The words for people are in `desktop.request.graphql.told`.
- `check` follows the validation of the specification of October 2021: names, selections, arguments and values down to the last item, variables through every fragment, cycles, spreads that can never apply, fields that share a name in the answer, names that are there twice, and fragments that nobody uses. More than one operation, or one without a name beside others, is `Several` or `Nameless`, because the app sends no `operationName`. It does not judge where a directive stands or whether it repeats, nor anything about a `{{variable}}` of the app or the names it may stand for. Comparing fields is bounded: past `MOST_MERGED` pairs the rest of that rule is left out.
- `offers` gives what may stand in `from..to`, the word around `at`. Names of variables and directives come without their sign, except a variable where a value belongs.
- `toggled` puts the field at `path` into the operation at `at`, or takes it out. `path` goes from the root down; the parts of one type of a union are under `condition(name)`. A new field brings the fields above it, arguments that it cannot do without as variables with a first value, and one part of itself when it has parts. Everything else in the text stays as it is written. The last field of a parent takes the parent along. A field that would clash with one in the answer gets an alias, such as `value2`. No tick adds a fault to the query: `Refusal` says why nothing was changed (`Unread`, `Elsewhere`, `Comment` for a comment inside what would go, `Needed` for an argument that the field cannot do without, `Fragment`, `Conflict`, `Invalid`).
- `tidied` changes only spaces, commas and line breaks; comments stay between the same words, and the text keeps its kind of line break. The error is the place where it stops.
