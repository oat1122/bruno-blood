# `script.js`: reading JavaScript

```blood
pub fn read(src: str) -> Program fails { Syntax }     // Syntax { at, detail }: the first problem and its byte
pub fn spot(src: str, at: u64) -> Spot                // line and column of a byte, from 1, the column in characters
pub const DEEPEST: u64 = 1000                         // levels inside each other; more is a Syntax with its place
```

It reads ECMAScript 2023 as the body of an async function: `await` and `return` may stand at the top, and so may `import`
and `export`. It needs no service and does not run anything. Time and memory grow with the length of the text only.

## Walking the tree

`Program.body` holds the ids of the statements. An id leads to a node, and a node has a `kind` and a `place`:

```blood
fn Walk.stmt(mut w: Walk, id: StmtId) {
    match w.p.stmt(id).kind {
        .Expr { value } => w.expr(value)
        .Function { function } => w.function(function.view())     // the parts in a Box need .view()
        ...
```

`Program.expr`, `.stmt` and `.pattern` do the same for `Expr` (`expr.blood`), `Stmt` (`stmt.blood`) and `Pattern`
(`parts.blood`). A tree is at most `DEEPEST` levels high, so a walk may call itself: a test does so at that height.
`shape_tests.blood` and `shape_expr_tests.blood` are a whole walk: every kind once.

- Brackets are no nodes. `(a, b)` has the place of `a, b`, and `(a?.b).c` is a `Member` around a `Chain`.
- `Chain` is the part that a `?.` skips when there is nothing: give `undefined` for all of it. The links with `optional`
  inside it ask the question.
- What stands left of `=`, in declarations and in parameters is a `Pattern`. `+=` and `++` have an `Expr` as target.
- `{ a }` reads as `{ a: a }`, in values and patterns.
- `Template.pieces` starts and ends with a text and has one between two values. The place of a text is its raw form.
- `Program.halves` lists escapes like `\uD83D` without their other half. The tree has U+FFFD there: refuse or warn.

## Comments

`Program.before(id)`, `.behind(id)` and `.inside(id)` give the comments of a statement. `Program.comments` has all of them
in order. A comment belongs to the statement right after it, or else to the one before it, or else to the one around it.

## Not checked

Names used twice in one scope, private names nobody declared, where `super`, `new.target`, `yield` in parameters and
`arguments` may stand, a second `constructor`, the pattern of a regular expression (only its flags), and what only strict
mode forbids. Not JavaScript here: HTML comments, JSX, TypeScript, and what came after 2023 (`with { }` behind `import`,
`using`, decorators). `for (await of a)` at the top takes `await` for a name.
