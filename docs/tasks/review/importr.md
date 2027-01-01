# Review: where an import comes from (W9) and the page of the OpenAPI sync (X2)

Review at the head of `main`. Codex wrote both. Write tests, change nothing in the product code, commit nothing. In this order:

1. **W9** `git show 526735fd` (`pkg/collection/exchange/{source,archive}/`; its task: `docs/tasks/done/sources.md`, check each "Must").
   - Nothing is ever written outside of the new folder: `..`, absolute, links, case and Unicode forms that APFS folds, names that differ only by a trailing dot or space, a folder swapped for a link while it unpacks, a destination that exists already. If it fails half way nothing stays, and nothing that was there before goes.
   - Limits hold before anything is written, also when the central directory and the local headers disagree, with Zip64 fields, with data descriptors. Build such files in memory, keep what would be unpacked below 50 MB, watch how time grows with small ones.
   - Kinds: a file that is broken, a file that is two kinds at once, 200 MB that are nothing (do not write it to the disk).
   - Addresses: passwords in them, `user@host:path`, ports, IPv6, IDN, `file:`, redirects to another host or from https to http.
2. **X2** `git show 6abf740b 725bcf03` (`apps/desktop/openapi/sync/`, `apps/desktop/catalog/syncs.blood`, `apps/desktop/shell/sync.blood`, `main.blood`; contract `pkg/collection/exchange/sync/API.md`).
   - Nothing is fetched before this machine allowed the source, and nothing after trust was taken away; no cookie, key or proxy password goes with it.
   - Text typed in tabs, files changed outside, a collection that changes, closing the page, quitting: at any moment between check, choice and apply nothing of a person is lost and nothing is written that they did not see.
   - A late answer of an old check never becomes the answer of a new one. The page never blocks the window.
   - 5,000 rows: one idle frame count (0), one choice for a group, search.

For every finding: a failing test, the input, the wrong result, the right one, how bad it is for a person. Say plainly for both: MERGE or FIX FIRST. Servers only on this computer that you start and stop yourself. Made-up values only.
