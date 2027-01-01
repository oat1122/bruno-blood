# Review: the page of an API description (X3)

Review at the head of `main`. Another vendor's model wrote `apps/desktop/openapi/spec/`, `apps/desktop/shell/spec.blood` and small hooks in `apps/desktop/shell/`, `main.blood`. Its task: `docs/tasks/done/specpage.md`, check each "Must". Write tests, change nothing in the product code, commit nothing.

1. What the page shows against the file: parameters inherited from the path, `$ref` in every place, circles, `allOf`/`oneOf`/`anyOf`, `nullable` and type lists, enums with 500 values, examples, headers of answers, security (and its absence `[]`), servers with variables, Swagger 2.0 against OpenAPI 3.0 and 3.1. Nothing may be missing without a word.
2. The button that makes a request: name that exists already, folder that is gone, unsaved work in other tabs, a click twice, a collection that changes while it works. The file it makes opens and can be sent.
3. Files that change, vanish, break or become another kind while the page is open; a late answer for a file that was left.
4. Descriptions come from strangers: HTML and links in Markdown, addresses that are not http, very long words, control characters, text that runs right to left. Keep files small and watch how time grows; nothing is fetched on its own.
5. 5,000 operations: opening, scrolling, searching, idle frames 0, memory after closing.
6. Keyboard only, small window 900x600, Thai text not cut.

For every finding: a failing test, the input, the wrong result, the right one, how bad it is for a person. Say plainly: MERGE or FIX FIRST. Made-up values only; no network beyond this computer.
