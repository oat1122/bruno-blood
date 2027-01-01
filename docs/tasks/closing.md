# Task: tabs: closing, saving, going back

Branch `feat/closing`, made from `main`. You are its only writer.
Yours: `apps/desktop/{tabs,notice}/`, `apps/desktop/request/{view,update,state}.blood` (the split), `apps/desktop/shell/{host,held}.blood` where closing is decided, and their tests.
Shared files (`apps/desktop/shell/{state,update,view,jobs,route,host,bar,menu}.blood`, `shortcut/command.blood`, `main.blood`, `package.blood`) take only the few lines that connect your part. If the job cannot be done inside this scope, make the smallest change outside it, say so, and go on. Another writer works on other gaps at the same time.

## What is missing
A comparison by reading found these gaps between the original (`$BRUNO`, read only) and ours. Read the original's code for each one first, then ours: if it is there already, say where and skip it. Paths in the rows start as follows: A = `packages/bruno-app/src`, C = `A/components`, E = `packages/bruno-electron/src`, L = `packages/bruno-cli/src`; ours start under `apps/desktop` without `.blood`; W = `pkg/widget`.

| ID | Feature | State | What there is |
|---|---|---|---|
| 04:66 · U07 | Close multiple drafts | part | shell/update:34 → notice/view:40 offers discard or back. No ordered draft list with Save All in that dialog. · `A/providers/App/ConfirmAppClose/SaveRequestsModal/index.js:422` | **Loss:** No draft list with Save All when closing tabs or quitting. Cancel first to save.
| 06:43 · P8 | Quit with drafts | part | shell/host:12 → shell/update:206 → notice/view. Waits and asks, lacks a combined list and save-on-quit. Individual settings tabs do offer Save. shell/quit_drafts_tests:30. · `E/index.js:434` | **Loss:** No draft list with Save All when closing tabs or quitting. Cancel first to save.
| 04:91 · U14 | Autosave | part | shell/settings:47 uses one deadline for dirty tabs. Environment drafts lack independent timers. Minimum 200 ms. D33. · `A/providers/ReduxStore/middlewares/autosave/middleware.js:142` | **Loss:** Editing another tab delays autosave. Environment drafts need manual saving.
| EX:01 · U07 | Tab context actions | part | tabs/view and shell/bar offer Close and Close All. No Revert, Close Others, Left, Right or Saved. Clone is in the tree. · `C/RequestTabs/RequestTab/index.js:859` | **Loss:** Cannot revert a tab or close others, saved tabs, or tabs on one side.
| 04:64 · U07 | Preview and reopen | part | tabs/state open deduplicates and tabs/update reopens. No replaceable preview or promotion on edit. · `A/providers/ReduxStore/slices/tabs.js:146` | **Loss:** Each opened request stays open. No reusable preview tab.
| 04:65 · U07 | Tab strip | part | tabs/view supports drag and middle click, shell/update_tests:158. Overflow list replaces scrolling. No italic preview. · `C/RequestTabs/RequestTab/index.js:687` | **Loss:** Overflow uses a list, with no preview styling or incremental strip scrolling.
| 04:68 · U06 | Request and response divider | part | request/view:12 → W/split/divider uses 160 or 80 minima. No edge collapse or reopen. Size shared across tabs. · `C/RequestTabPanel/index.js:59` | **Loss:** Cannot drag a pane shut or keep a different split per tab.
| 05:41 · U7 | Request tab layout | part | shell/view → request/view and request/state use one split for all tabs. No per-tab edge collapse and restore. See 04:68. · `C/RequestTabPanel/index.js:135` | **Loss:** Cannot drag a pane shut or keep a different split per tab.
| 04:57 · U08 | Sidebar resizing | part | request/view:7 and request/update clamp at 180 and reserve 420. No 220–600 range or drag below 150 to hide. · `C/Sidebar/index.js:23` | **Loss:** Dragging the sidebar cannot collapse it and the size limits differ.

## Decided
1. Closing several tabs or the app with unsaved work shows one list of them (name, folder, what kind), each with a tick, and "save all", "save what is ticked", "do not save", "back". Saving goes through the same way as ⌘S, a save that fails keeps the app open and says which and why. New requests that have no place yet are listed too.
2. Autosave has a deadline for each open thing by itself, environments included, so that typing in one never delays another.
3. The menu of a tab: revert to the file (asks when something is lost), close, close the others, to the left, to the right, the saved ones, all.
4. A single click in the tree opens a preview tab in italics that the next click replaces; a double click, an edit or a send makes it stay. A setting turns previews off.
5. The strip scrolls with the wheel and shows that more lies beyond; the list of all tabs stays.
6. The split between request and response is remembered for each tab, snaps shut at the edge and opens again with a double click. The sidebar goes from 220 to 600 and hides when it is dragged below 150.

For all of it: words on the screen in Thai with "request" and "collection" as they are, the look of `docs/design/README.md`, everything also by keyboard, no frame while nothing changes, nobody's typed text is lost without a word, secrets never on the screen or in a file by themselves. Add rows to `docs/differences.md` for what is different on purpose. Do not build what the rows do not ask for.

## Done when
`tools/blood.sh check --all-errors .`, lint of your files, and `tools/blood.sh test apps/desktop/tabs apps/desktop/notice apps/desktop/request apps/desktop/shell --skip-tag slow` pass, with a test for each row; files under about 200 lines, one job each. A picture in `docs/design/screens/` (dark and light) for each new page or dialog, and you have looked at it. If you changed `main.blood`, a release build of `apps/desktop` too. Never run the whole suite.
Put several things into one command, compile seldom. `ok listed=… failed=0 refused=0` is the only proof of a pass, not the exit code.
Report: per ID what is done and how a person reaches it, what is left out and why, existing tests whose expectation changed, numbers where something can be slow, last lines of every command, what a reviewer should look at first.
