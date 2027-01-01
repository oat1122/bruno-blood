# Task: the app on this Mac: start, menus, settings

Branch `feat/system`, made from `main`. You are its only writer.
Yours: `apps/desktop/settings/` (not proxy and certificates), `apps/desktop/shell/{host,bar,clone}.blood`, `apps/desktop/session/`, `apps/desktop/cookie/`, `apps/desktop/git/`, `pkg/mac/menu/`, `pkg/collection/git/transfer*`, and their tests.
Shared files (`apps/desktop/shell/{state,update,view,jobs,route,host,bar,menu}.blood`, `shortcut/command.blood`, `main.blood`, `package.blood`) take only the few lines that connect your part. If the job cannot be done inside this scope, make the smallest change outside it, say so, and go on. Another writer works on other gaps at the same time.

## What is missing
A comparison by reading found these gaps between the original (`$BRUNO`, read only) and ours. Read the original's code for each one first, then ours: if it is there already, say where and skip it. Paths in the rows start as follows: A = `packages/bruno-app/src`, C = `A/components`, E = `packages/bruno-electron/src`, L = `packages/bruno-cli/src`; ours start under `apps/desktop` without `.blood`; W = `pkg/widget`.

| ID | Feature | State | What there is |
|---|---|---|---|
| 06:44 · P1 | Single-instance handoff | missing | main and shell/host have no app lock or second-launch focus handler. Separate executable launches can open independent sessions. · `E/index.js:204` | **Loss:** A second executable launch has no app-level handoff to the first window.
| 06:46 · P2 | Preferences persistence | part | settings/values:59 decodes a native record with defaults. No import, deep merge or migration of Bruno preferences. settings/settings_tests:5. · `E/store/preferences.js:425` | **Loss:** Bruno preferences are not merged or migrated on first use.
| 06:54 · P6 | Dotenv, shell and system proxy | part | shell/sender:137 layers collection over workspace over main:619 inherited process values. No login-shell environment load for the GUI. settings/proxy uses macOS. · `E/store/shell-env-state.js:1` | **Loss:** GUI requests do not load variables added only by login shell startup files.
| 04:83 · U13 | Preferences pages | part | settings/view and settings/values lack cache clearing, font controls, preview ceiling, default location and global HTTP version. D423/426–429. · `C/Preferences/General/index.js:405` | **Loss:** Cannot set global protocol, preview limit, font or default folder, or clear caches.
| 06:42 · P1 | Window, zoom and menus | part | shell/host:7 and shell/route restore size and zoom, no position or maximized state in session/state. Menu omissions at 04:55. D428. · `E/store/window-state.js:16` | **Loss:** No restoration of window position or maximized state.
| 04:55 · U06 | macOS menus | part | shell/bar:24 → command dispatcher. No native Open/Clear Recent, Force Quit or About Bruno entries. · `E/app/menu-template.js:18` | **Loss:** No native Open Recent, Clear Recent, Force Quit or About commands in our menu definitions.
| 04:56 · U06 | Status bar | part | shell/view:37 has Cookies and Devtools. No version or theme picker here. Search and preferences moved. · `C/StatusBar/index.js:90` | **Loss:** No direct status-bar theme picker or version label.
| 06:64 · P13 | Git clone and remote service | part | shell/clone → git/clone and pkg/collection/git/transfer. No remote branch and SSH key selection in clone. D196. pkg/collection/git/cancel_tests:31. · `E/ipc/git.js:58` | **Loss:** Cannot choose a branch or SSH identity before cloning.
| 04:72 · U10 | Clone Git repository | part | shell/menu → git/clone_view has progress and stop, uses default branch and configured identity. No branch or SSH key picker. D196. · `C/Sidebar/CloneGitRespository/index.js:513` | **Loss:** Cannot choose a branch or SSH identity before cloning.
| 04:94 · U15 | Cookie manager | part | shell/view → cookie/view and cookie/update edit fields, search and clear domains. No raw Set-Cookie input. D52. · `C/Cookies/ModifyCookieModal/index.js:98` | **Loss:** Cannot paste a raw Set-Cookie line in the cookie editor.
| EX:06 · U09 | Generate documentation from window | missing | shell/menu and shell/bar offer sharing and code, no collection HTML documentation export dialog. W12 CLI excluded. · `C/Sidebar/Collections/Collection/CollectionRow/index.jsx:514` | **Loss:** Cannot generate collection documentation from the window.
| 04:73 · U12 | Visual request diff | part | git/diffs and openapi/sync/review show changes. No collapsible before and after viewer by URL, params, headers, auth and body. · `C/Git/VisualDiffViewer/VisualDiffContent/index.js:46` | **Loss:** Cannot review a request diff by section with unchanged sections collapsed.

## Decided
1. A second start of the app brings the first window to the front and hands over what it was asked to open. A lock file of the app that died does not lock anybody out.
2. The window comes back where it was and as large as it was, on a screen that still exists.
3. Variables that only the login shell knows (PATH and the like) reach scripts as `process.env`: read once in the background with a limit of time, never holding up the start, and with a switch in the settings.
4. Settings of an installed Bruno can be taken over on a click (proxy, request defaults, layout), read only, saying what was taken. Nothing of it by itself.
5. Settings: size and family of the editor's font, version of HTTP, the folder that is offered for new collections, clearing of what is cached (saying what that is and how large). No limit on the preview.
6. The menu of the app has About (version, commit), Open Recent with "clear"; the bar at the bottom has the version. Force Quit belongs to macOS.
7. Cloning can choose a branch and an SSH key by its path; never read the key itself. The diff of a request in Git can be seen by part (address, parameters, headers, sign-in, body, scripts), those without a change folded.
8. A whole `Set-Cookie` line can be pasted into the cookie page. "Make documentation" in the menu of a collection uses the engine of the command line (`pkg/convert/docs`).

For all of it: words on the screen in Thai with "request" and "collection" as they are, the look of `docs/design/README.md`, everything also by keyboard, no frame while nothing changes, nobody's typed text is lost without a word, secrets never on the screen or in a file by themselves. Add rows to `docs/differences.md` for what is different on purpose. Do not build what the rows do not ask for.

## Done when
`tools/blood.sh check --all-errors .`, lint of your files, and `tools/blood.sh test apps/desktop/settings apps/desktop/session apps/desktop/cookie apps/desktop/git apps/desktop/shell --skip-tag slow` pass, with a test for each row; files under about 200 lines, one job each. A picture in `docs/design/screens/` (dark and light) for each new page or dialog, and you have looked at it. If you changed `main.blood`, a release build of `apps/desktop` too. Never run the whole suite.
Put several things into one command, compile seldom. `ok listed=… failed=0 refused=0` is the only proof of a pass, not the exit code.
Report: per ID what is done and how a person reaches it, what is left out and why, existing tests whose expectation changed, numbers where something can be slow, last lines of every command, what a reviewer should look at first.
