# scratch (04:67 U07, 06:58 P8, 06:47 P5) — paused, reading and design done, no code yet
Branch `feat/scratch`, worktree `bruno-blood-scratch`, still at 955a9902. No file changed, nothing compiled, no test run, `scc.py` not run.
Sheet: `docs/tasks/scratch.md`. Own scratch files: `build/`.

## Original
- `C/StartPage/index.js:24`: "Or create new" HTTP, GraphQL, gRPC, WebSocket, made in a hidden scratch collection. Beside a collection a transient request acts like an item at its root (inherits variables, headers, auth).
- `E/services/transient/index.js:26`: folder per process under userData/tmp/transient; stale ones deleted at start. `E/app/onboarding.js:24`: imports the sample by itself at first launch (ours: only on a click).

## Ours (apps/desktop/shell unless said)
- `documents.blood` `edited` bumps `s.revision`, saves later; `shut`, `save`, `kept`, `attach`. `route.blood` `take(.Loaded)` empties `s.documents`/`s.tabs`; `snapshot`; `finish`. `jobs.blood` `Job`/`Completion`, `jobs(mut s)`, `perform`.
- `bar.blood` `choose` blocks most commands when no collection is open; `view.blood` `is_clear`, `draw` (start page without collection, else `main_area`); `exchange.blood` `shows_panel`, `can_share`.
- `outside.blood` `look` keeps the tab's id for a file at its path; `follow_items` shuts tabs that are not in the tree. `trust.blood` `is_trusted`. `order.blood` `leave`/`grant(.Leave)`. `sync_home` in `main.blood` = pattern for giving a home folder.
- `shortcut/command.blood` `ROWS: [Row; 42]`; plain ⌘T is free (⇧⌘T = Reopen).
- `catalog/catalog.blood`: service method with a default body (`scripts`, `mock`) = pattern; `catalog/secrets.blood` `keep_file`; pkg `collection/format/renaming.blood` `give_back`, `take_secrets`; pkg `store/secret` `forget_folder`, `move_folder`.
- `pkg/store/disk` has no permission argument (new files 0644, folders 0777 minus umask); `store.history.Scratch` opens 0600 with `std.sys.Fs.open_mode_os`; `Fs.create_dir_mode` exists.
- Dialog/list/field examples: `search/view.blood`, `openapi/spec/sheet_view.blood`, `exchange/view.blood`; `widget.overlay.{dialog,sheet}`, `widget.roll.{list,row,put}`, `widget.control.field`.

## Design
- `apps/desktop/scratch/` holds state (home, start stamp, counter, entries {id, name, due, busy, failed}); glue in new `shell/scratch.blood`; `is_scratch(s,id)` looks in the list; tab has `path = ""`, so it acts as a request at the collection's root.
- Storage: `<app support>/scratch/<stamp>-<n>/request.api` + `.lua`, one folder per request, home folder 0700 made in `main.blood`. Secrets through `keep_file` with that folder as Keychain folder; in memory they stay `.Unsaved`; restore with `give_back`. Keychain refuses → leave the file, tell, try next start.
- `Catalog.scratch(task)`: Recall, Keep, Drop, Folders, Move, Sample; code in `catalog/scratch.blood`; `Job.Scratch`/`Completion.Scratch`.
- Autokeep about 0.5 s after an edit (timer `scratch` in `host.declare`), flushed on quit and on switching collection; no `s.revision`. `dirty`, `auto_save`, `save_tabs`, `can_share`, `follow_items`, `look`, `begin_change` skip scratches. Closing a touched one asks Discard, then drops file and Keychain entries. `.Loaded` keeps scratch tabs, documents, replies.
- No collection open + scratch tab: `main_area` without sidebar; request and tab commands allowed, collection-only ones stay blocked; trusted.
- Command `NewRequest` ⌘T, start page buttons HTTP/GraphQL/WebSocket/gRPC. ⌘S on a scratch: dialog with name, collection (or new), folder; same tab id afterwards; scratch copy dropped only after the file is written.
- Sample: button on start page → `Folders.into` → small collection whose environment has a changeable localhost `host`; sends nothing.
- `Snapshot` gets the active scratch as a field with a default. Rows for `docs/differences.md`; pictures dark and light.

## Next step
Check `blank_request`, `card_edits`/`defaults.blood` without a collection, shell test helpers (`disk_tests`, `leaving_tests`, `shots.blood`); write `scratch/*` and `catalog/scratch.blood`, then glue, tests, pictures. Then `scc.py` (must end `[]`), one background run with one run (check + lint + tests), release build because `main.blood` changes, commit.
