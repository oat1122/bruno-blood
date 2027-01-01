# Review: what the assistant may see, and its tools (X16)

Review at the head of `main`. Codex wrote `pkg/ai/redact/` and `pkg/ai/tools/` (`git show e71be7e5`). The task it had is `docs/tasks/done/aisafe.md`: check its "Must" one by one. Write tests, change nothing in the product code, commit nothing.

What matters most, in this order:
1. **A secret that gets out.** Every way a value of the Keychain, a value learned from an answer, a password in an address, a cookie, a token of OAuth, a value from `.env` can stand in: request, params, headers, each auth mode, all bodies, variables of each level (also a secret whose value is a `{{name}}`), scripts, docs, names of files and folders, examples, answers, what the person types. Encoded (Base64 with other text in front, base64url, percent once and twice, JSON escapes, `\u`, HTML, hex), cut at the limit of 8,000 characters or in the middle of the match, overlapping secrets, very short ones, upper and lower case, over a line break. Compare with what `request.send.Veil` and `pkg/runner/pipeline/blind.blood` do: a gap there that is already known is not a new finding, a gap only here is.
2. **What the person is shown is exactly what goes out**: is there any public way to a `Cleared` that skips the search, or to text for a provider that is no `Cleared`. Does a count or a reason tell something about the value.
3. **Text that wants to be an instruction**: from an answer, docs, a script, a name. Can it end the quoting, become a tool call, or make a tool show more. Can `write_content` be accepted against another text than the one shown.
4. Tools: rounds, broken arguments, huge ones, sections that do not exist, a snapshot that got old.
5. Speed: 500 variables with 5 MB, 5,000 requests in a search. Look at how time grows with size, keep the inputs small.

For every finding: a failing test, the input, the wrong result, the right one, how bad it is for a person. Say plainly: MERGE or FIX FIRST. Made-up values only, no network, no Keychain of this machine.
