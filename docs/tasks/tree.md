# Task: the tree: copy, move, several at once

Branch `feat/tree`, made from `main`. You are its only writer.
Yours: `apps/desktop/sidebar/`, `apps/desktop/shell/{menu,tree,examples}.blood`, `pkg/collection/edit/` for what the engine lacks, and their tests.
Shared files (`apps/desktop/shell/{state,update,view,jobs,route,host,bar,menu}.blood`, `shortcut/command.blood`, `main.blood`, `package.blood`) take only the few lines that connect your part. If the job cannot be done inside this scope, make the smallest change outside it, say so, and go on. Another writer works on other gaps at the same time.

## What is missing
A comparison by reading found these gaps between the original (`$BRUNO`, read only) and ours. Read the original's code for each one first, then ours: if it is there already, say where and skip it. Paths in the rows start as follows: A = `packages/bruno-app/src`, C = `A/components`, E = `packages/bruno-electron/src`, L = `packages/bruno-cli/src`; ours start under `apps/desktop` without `.blood`; W = `pkg/widget`.

| ID | Feature | State | What there is |
|---|---|---|---|
| 04:63 · U08 | Item clipboard | missing | shell/menu only duplicates in place. Cannot copy a folder or request then paste at a chosen destination. · `C/Sidebar/Collections/Collection/CollectionItem/CollectionItemRow/index.jsx:759` | **Loss:** Cannot copy and paste a request or folder into another folder.
| 04:60 · U08 | Multi-select and bulk actions | missing | sidebar/state has one current row. Cannot remove, expand or delete selected groups together. · `C/Sidebar/Collections/index.js:27` | **Loss:** Cannot select and delete, remove or expand groups of rows.
| 06:50 · P4 | File operations | part | shell/menu and shell/tree handle single-tree rename, move, duplicate, trash and reorder. No cross-root move or separate display and file name edits. · `E/ipc/collection.js:1164` | **Loss:** Cannot move items across roots or rename the display name and filename separately.
| 04:61 · U08 | Drag and reorder | part | sidebar/view:53 → sidebar/move only within one tree. No cross-collection drop. Folder edge zones are 5 pt. · `A/utils/collections/index.js:1693` | **Loss:** Cannot drag requests between collections.
| 04:62 · U09 | Row context menus | part | shell/menu → change supports CRUD below root. No Ignore, Info, Reveal, New App or root Clone action. · `C/Sidebar/Collections/Collection/CollectionItem/CollectionItemRow/index.jsx:595` | **Loss:** No Ignore, Info, Reveal or New App commands on tree rows.
| EX:05 · U09 | Clone whole collection | missing | shell/menu limits Duplicate to non-root rows. No local root copy dialog with a new destination. · `C/Sidebar/Collections/Collection/CollectionRow/index.jsx:469` | **Loss:** Cannot clone the entire local collection from its menu.
| 04:58 · U08 | Collection tree | part | sidebar/state and sidebar/view virtualize one tree. No multi-root lazy expansion or HTTP example children. See D314. · `A/utils/collections/flattenSidebarTree.js:155` | **Loss:** Cannot expand several collections or examples side by side in the tree.
| EX:07 · U09 | Rename item and file separately | part | shell/menu → notice/view has one name. No independent filename override when renaming. · `C/Sidebar/Collections/Collection/CollectionItem/RenameCollectionItem/index.js:72` | **Loss:** Cannot choose a different filename during a rename.
| 06:70 · P1 | Pickers, Finder and links | part | shell/panel supplies native file and folder dialogs and opens links. No Reveal in Finder command for an item. · `E/ipc/collection.js:2549` | **Loss:** Cannot reveal the selected file in Finder.
| 04:59 · U08 | Sidebar filter | part | sidebar/state refresh finds folded items but also includes matching App files. Bruno hides them. · `A/utils/collections/flattenSidebarTree.js:113` | **Loss:** Matching App files clutter filtered results.
| 04:87 · U13 | Keyboard commands | part | shortcut/command → shell/bar. No Save Workspace or sidebar item copy and paste. New creates a collection. Terminal and Open differ. D55. · `A/providers/Hotkeys/index.js:285` | **Loss:** No equivalent keys for workspace save or tree clipboard. New creates a collection.
| 05:86 · U17 | Response examples | part | shell/examples → request/http/examples stores under 4 MB and tries in place. No code generation from an example. D296–302. shell/examples_tests:91. · `C/Sidebar/Collections/Collection/CollectionItem/ExampleItem/index.js:190` | **Loss:** Cannot generate code for a saved example. Try sends in place.

19. No code from a saved example · `bruno-app/src/components/ResponseExample/ResponseExampleTopBar/index.js:190` · row 302 itself · row 302 · small (rows X7)

## Decided
1. ⌘C and ⌘V on a row copy a request, folder or several into the chosen folder, also of another collection that is open in the workspace. A name that is taken gets a number, scripts and examples go along, secrets do not.
2. ⌘-click and ⇧-click choose several rows, with the keys as well. Delete (into the Trash, one question that counts them), move, copy, expand and collapse work on all.
3. A drag into another collection moves it; the plan is written like every other change (whole or not at all, can be undone).
4. Every member of the open workspace can stand in the tree, unfolded side by side, read only when it is unfolded. 5,000 requests in each of ten members stay as fast as one today: measure.
5. The menu of a row: show in Finder, information (path, size, when changed, number of requests), ignore (as the original writes it into its settings), new App, and for the root of a collection "copy the collection" to a chosen place. An App file that does not match a search is hidden.
6. Name and file name can be given separately when renaming.
7. Examples stand under their request in the tree and have "code" in their menu.

For all of it: words on the screen in Thai with "request" and "collection" as they are, the look of `docs/design/README.md`, everything also by keyboard, no frame while nothing changes, nobody's typed text is lost without a word, secrets never on the screen or in a file by themselves. Add rows to `docs/differences.md` for what is different on purpose. Do not build what the rows do not ask for.

## Done when
`tools/blood.sh check --all-errors .`, lint of your files, and `tools/blood.sh test apps/desktop/sidebar apps/desktop/shell pkg/collection/edit --skip-tag slow` pass, with a test for each row; files under about 200 lines, one job each. A picture in `docs/design/screens/` (dark and light) for each new page or dialog, and you have looked at it. If you changed `main.blood`, a release build of `apps/desktop` too. Never run the whole suite.
Put several things into one command, compile seldom. `ok listed=… failed=0 refused=0` is the only proof of a pass, not the exit code.
Report: per ID what is done and how a person reaches it, what is left out and why, existing tests whose expectation changed, numbers where something can be slow, last lines of every command, what a reviewer should look at first.
