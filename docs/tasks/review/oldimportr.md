# Review: WSDL, Insomnia, one file of Bruno, and writing many files (W6, W4, W8, bulk)

Claude wrote all of it. Code: `pkg/convert/{wsdl,insomnia,bundle}/` and `pkg/collection/{edit,format}/` with the plan for many files (`git show b9fd9e11`). Rows W6, W4, W8 and "เขียนไฟล์จำนวนมาก" of `docs/progress.md`.

1. **Hostile files**: entities that grow (small ones only, watch how time grows), external entities and schemas (nothing may be fetched and no file outside read), a type that contains itself, depth 100,000, names with `/`, `..`, NUL, a name of 300 bytes, two items whose names differ only by case or by Unicode form, a file with a BOM, UTF-16, broken UTF-8, 50 MB (built in memory).
2. **The same result as the original** for its own examples: `$BRUNO/packages/bruno-converters/tests/{wsdl,insomnia,opencollection,bruno}`: take ten cases each that our tests do not have and compare field by field. What we do on purpose in another way is in `docs/differences.md`.
3. **Nothing is lost without a word**: everything the reader leaves out appears in its notes, with the place it came from. A secret of the source lands where secrets belong, never in a plain file.
4. **Many files at once**: a write that stops at any step (use the fake disk that the tests have) leaves all old files or all new files, and the next start repairs it; a file that another program changed meanwhile is not overwritten; a full disk; a read-only folder; 5,000 files do not hold 5,000 open handles.
