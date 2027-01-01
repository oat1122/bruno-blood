# Task: workspaces: find, manage, export

Branch `feat/spaces`, made from `main`. You are its only writer.
Yours: `apps/desktop/shell/collections.blood`, `apps/desktop/start/`, `apps/desktop/search/`, `apps/desktop/workspace/`, `pkg/collection/{workspace,search,discover}/`, `pkg/collection/exchange/workspace/` and their tests.
Shared files (`apps/desktop/shell/{state,update,view,jobs,route,host,bar,menu}.blood`, `shortcut/command.blood`, `main.blood`, `package.blood`) take only the few lines that connect your part. If the job cannot be done inside this scope, make the smallest change outside it, say so, and go on. Another writer works on other gaps at the same time.

## What is missing
A comparison by reading found these gaps between the original (`$BRUNO`, read only) and ours. Read the original's code for each one first, then ours: if it is there already, say where and skip it. Paths in the rows start as follows: A = `packages/bruno-app/src`, C = `A/components`, E = `packages/bruno-electron/src`, L = `packages/bruno-cli/src`; ours start under `apps/desktop` without `.blood`; W = `pkg/widget`.

| ID | Feature | State | What there is |
|---|---|---|---|
| 04:93 · U15 | Global search | part | shell/bar → search/work searches the active collection. Cannot find a request in a different workspace member without switching. D144–145. · `C/GlobalSearchModal/index.js:3` | **Loss:** Search cannot jump to a request in another collection of the same workspace.
| 04:69 · U10 | Manage workspaces | part | shell/collections:32 and shell/menu can create from parent, import and change members. No workspace registry, rename or removal UI. D315/422. · `C/ManageWorkspace/index.js:28` | **Loss:** Cannot manage, rename or remove workspaces from a central list.
| 06:48 · P5 | Workspace startup | part | shell/collections and pkg/collection/workspace/workspace discover an enclosing workspace. No auto-created default or active-first multi-workspace restore. D314–315. · `E/store/default-workspace.js:17` | **Loss:** No default workspace registry or reopening several workspaces at startup.
| EX:20 · U10 | Import a Bruno workspace ZIP | part | shell/menu → catalog/imports:8 → pkg/collection/exchange/workspace/bring imports unpacked folders only. Unreadable members can be skipped. D320. · `E/ipc/workspace.js:415` | **Loss:** Must unpack a Bruno workspace before import.
| EX:03 · P5 | Export workspace | missing | shell/menu and exchange/sharing export one collection. No ZIP containing a workspace and its shared environments. · `E/ipc/workspace.js:353` | **Loss:** Cannot export a workspace and its environments as one ZIP.
| 04:71 · U10 | Workspace Git remotes | part | shell/collections:21,68 shows absent members and fetches known remotes. Cannot attach or detach a member remote here. D421. · `E/ipc/workspace.js:661` | **Loss:** Cannot connect or disconnect a collection remote from its workspace.
| EX:04 · P5 | Move collection into workspace | missing | shell/collections:32 changes membership only. Cannot move the actual folder into a workspace from the menu. · `E/ipc/collection.js:346` | **Loss:** Membership changes do not move the collection folder into the workspace.
| 04:70 · U10 | Workspace overview and docs | part | shell/collections lists members. No totals, quick actions or workspace Markdown. D420. · `C/WorkspaceHome/WorkspaceOverview/index.js:114` | **Loss:** No workspace-wide statistics or shared Markdown page.
| EX:02 · U08 | Workspace member order | missing | shell/collections lists members in stored order. Cannot cycle A–Z, Z–A or reorder collections in the workspace. · `C/Sidebar/Sections/CollectionsSection/index.js:110` | **Loss:** Cannot sort or rearrange the workspace member list.
| 04:54 · U06 | Title bar | part | shell/view:7 and shell/menu switch collections. No pinned workspace list or Home button. · `C/AppTitleBar/index.js:179` | **Loss:** Cannot pin a workspace or return Home from the title bar.
| 06:57 · P8 | Recent collections | part | session/state caps history at 20, shell/collections shows eight nonmembers. start/update flags unavailable folders, without pruning confirmed deletions or retaining 50. · `E/services/recent-collections/index.js:7` | **Loss:** History stops at 20 and flags inaccessible folders without pruning deleted ones.
| 04:76 · U10 | Open collection dialog | part | start/view, start/discover and shell/menu split recents, scan, folder, import and Git. No drop or saved search locations. D413–415. · `C/OpenCollectionModal/index.js:27` | **Loss:** No drag-in or remembered search locations in the open flow.
| 06:60 · P10 | Discover collections | part | start/view → shell/search → main:685 → pkg/collection/discover/walk. One selected folder, depth 6, same device. No whole-computer, 32-level or cloud-placeholder handling. D414. · `E/services/collection-scan/scan.js:14` | **Loss:** Scan is limited to a chosen folder and six levels. No whole-machine or cloud-aware scan.

10. A workspace cannot be exported as a ZIP, nor imported from one · `bruno-electron/src/ipc/workspace.js:353,413,415`, `bruno-app/src/components/RequestTabs/CollectionHeader/index.js:346` · `workspace` with `zip` or `export` in `apps/desktop` and `pkg`: nothing. A workspace folder can be imported · row 411 says only that this one window takes no workspace ZIP. Export: no row · middle (rows I22)

## Decided
1. ⌘K finds requests in every collection of the open workspace; choosing one switches to it and opens it. 10 members with 5,000 requests each: first hits under 20 ms after the first look, nothing read before somebody searches.
2. A page of workspaces: those that were opened, with rename, take out of the list, show in Finder, pin. The last one opens again at the start. No workspace is made on its own.
3. A workspace goes out as one ZIP and comes in as one, ours and Bruno's: through `collection.exchange.{archive,workspace}` and the rules on secrets that sharing a collection has. A member that cannot be read is named, never left out in silence.
4. Members can be sorted by name and dragged, a collection from elsewhere can be moved or copied into the workspace, a Git remote of a member can be set and removed.
5. The page of the open workspace shows how many collections, requests and environments there are, and a Markdown page that belongs to it.
6. The list of recent ones keeps 50 and drops a folder only after the person says so. Folders dropped on the window open. The search for collections goes 32 levels deep, leaves out what is only in the cloud (do not download it), and can start at the home folder.

For all of it: words on the screen in Thai with "request" and "collection" as they are, the look of `docs/design/README.md`, everything also by keyboard, no frame while nothing changes, nobody's typed text is lost without a word, secrets never on the screen or in a file by themselves. Add rows to `docs/differences.md` for what is different on purpose. Do not build what the rows do not ask for.

## Done when
`tools/blood.sh check --all-errors .`, lint of your files, and `tools/blood.sh test apps/desktop/start apps/desktop/search apps/desktop/shell/workspace_tests.blood pkg/collection/workspace pkg/collection/search pkg/collection/discover pkg/collection/exchange --skip-tag slow` pass, with a test for each row; files under about 200 lines, one job each. A picture in `docs/design/screens/` (dark and light) for each new page or dialog, and you have looked at it. If you changed `main.blood`, a release build of `apps/desktop` too. Never run the whole suite.
Put several things into one command, compile seldom. `ok listed=… failed=0 refused=0` is the only proof of a pass, not the exit code.
Report: per ID what is done and how a person reaches it, what is left out and why, existing tests whose expectation changed, numbers where something can be slow, last lines of every command, what a reviewer should look at first.
