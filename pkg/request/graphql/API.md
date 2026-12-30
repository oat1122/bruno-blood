# GraphQL

Use `request.graphql` for everything about a query that needs no server: read a schema, compare a query with it, offer names, and put fields in with a tick. Sending a query is the work of `request.send` like for any other request. Nothing here needs a service.

```blood
read(text: str) -> Schema fails model.Problem            // SDL, or the JSON of an introspection
read_answer(text: str) -> Schema fails model.Problem     // the answer of a server
question(job: request.send.Job) -> request.send.Job      // the same server, asked for its schema
outline(text: str) -> Outline
check(schema: Schema, text: str) -> Vec<Fault>
offers(schema: Schema, text: str, at: u64) -> Offers
toggled(schema, query, variables, at, word, path) -> Option<Change>
toggled_argument(schema, query, variables, at, word, path, name) -> Option<Change>
tidied(text: str) -> Result<str, u64>
```

## One line

- All places are bytes in the text. `Span` is half open.
- `read` takes a file. A file with queries in it, one without a type, and a type that is there twice are problems. `Problem.line` is 0 when no line is to blame. `read_answer` quotes the errors of the server when there is no schema in the answer.
- `question` keeps the address, method of sign-in, headers and settings of the request, and drops its captures, assertions and scripts. It never opens a browser: a request without a token fails with `SignIn`.
- `outline` reads as far as it can. `broken` has the first place that makes no sense; the operations before it are there. `Outline.at(place)` is the operation that holds a caret. A fragment is an operation with the word `fragment`.
- `check` gives at most 50 faults in the order of the text. A `Fault` has the words that it is about: `word` is the one in the text, `of` its owner, `meant` a name that is close to it or, for `Syntax`, what belongs there. The words for people are in `desktop.request.graphql.told`.
- `offers` gives what may stand in `from..to`, the word around `at`. Names of variables and directives come without their sign, except a variable where a value belongs.
- `toggled` puts the field at `path` into the operation at `at`, or takes it out. `path` goes from the root down; the parts of one type of a union are under `condition(name)`. A new field brings the fields above it, arguments that it cannot do without as variables with a first value, and one part of itself when it has parts. Everything else in the text stays as it is written. None when the text cannot be read or the operation is of another kind than `word`.
- `tidied` changes only spaces and line breaks; comments stay. The error is the place where it stops.
