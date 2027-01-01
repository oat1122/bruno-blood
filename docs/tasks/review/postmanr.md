# Review: what leaves the app and what is turned (W3, W7, J4, X6, mock engine)

You review code that Codex wrote. Review at the head of `main`. Write tests, fix nothing in the product code, commit nothing.
Order, and stop when you have used your budget sensibly:
1. **J4** `pkg/collection/exchange/scripts/`, `pkg/convert/js/report/` (commit 9e73941): files of a person must never be written over without the leave of that row, the journal is whole or nothing, hostile names (`..`, links, case, unicode), history that was tampered with, `marks` on odd Lua, no source text in anything that is kept or copied.
2. **W7** `pkg/convert/openapi/write/` (2389d3d, later fix in `prose` e733d6e: `explains` answers true when the value behind `:` is empty, look at that one): is the output valid OpenAPI 3.0.3 and 3.1.0 for every kind of request, does it come back through our own reader, does a secret get out by any way.
3. **W3** `pkg/convert/postman/write/` (87c3d3f): valid Collection v2.1, comes back through our reader, secrets, scripts, variables of folders, examples.
4. **X4** `pkg/mock/engine/` (dc2e114): rules, order of answers, limits, half requests, slow clients, stop while serving, secrets in the log, binding to 127.0.0.1 only.
5. **X6** `pkg/collection/git/` was reviewed on its page already: only look at what no test covers.
For every finding: a failing test, the input, what the original does (`$BRUNO`, read only), how bad it is for a person. Say plainly for each part: MERGE or FIX FIRST.
