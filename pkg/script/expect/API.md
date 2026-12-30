# Additional assertions

See [script.expect](../API.md#scriptexpect) for setup and the existing assertion words.

- `local e = expect(x)` starts a fresh chain on each use. A chained `property` still changes the subject within that chain.
- `test.skip(name, fn)` records `Skipped` without running the body.
- `to.have.jsonSchema(schema [, options])` and `to.Not.have.jsonSchema(...)` use the same validator as `require("schema")`.
- `instanceOf(class)` and `throw(ErrorClass [, substring])` use the converted script's class hierarchy. Lua tables may use their metatable as the class for `instanceOf`.
- `a(name)` accepts type names from the value's metatable. `arguments()` accepts a list because the converter represents arguments with `js.array(...)`.
- `extensible()`, `sealed()` and `frozen()` read JavaScript object state where available. `ownPropertyDescriptor(name [, descriptor])` checks an own data property and changes the subject to the descriptor.
- `iterable()` checks lists, strings, sets, maps, iterators and URL search parameters. `containSubset(value)` compares nested parts, with unordered inclusion for lists.
- `expect(fn).to.increase(object, key).by(n)` and `decrease` or `change` call the function once. A getter can replace the object and key.
