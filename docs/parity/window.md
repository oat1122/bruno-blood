# Window parity · R1

## Counts

| Scope | there | other | part | missing | not wanted | Held out | Rows |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 04 · Shell | 4 | 10 | 32 | 3 | 2 | 0 | 51 |
| 05 · Request and response | 6 | 12 | 39 | 4 | 0 | 1 | 62 |
| 06 · Services | 2 | 10 | 11 | 3 | 2 | 1 | 29 |
| Survey subtotal | 12 | 32 | 82 | 10 | 4 | 2 | 142 |
| Additional checks | 1 | 7 | 6 | 8 | 2 | 0 | 24 |
| **Total** | 13 | 39 | 88 | 18 | 6 | 2 | 166 |

Static code review of bruno-blood 49e45ba4 against Bruno 820a6da8d. All 142 survey rows are listed. The additional checks cover actions not given their own row. Counts are per row, so related UI and service rows count separately. U21 variable card and X17 Copilot are held out as requested. Other ongoing work is excluded from gap decisions. No tests, apps or compilers ran.

The feature tables have no individual IDs. Each ID uses survey number and source line, followed by the nearest U or P work package from its task list. EX marks an additional check. D numbers are lines in docs/differences.md. Plan and goals refer to docs/plan.md and docs/goals.md.

Original paths start under packages. A = bruno-app/src, C = A/components, E = bruno-electron/src, L = bruno-cli/src. Our file names start under apps/desktop and omit .blood. W = pkg/widget. Paths starting with pkg or apps are repo-relative. A test reference points to source evidence only.

## Missing and partial features in order of impact

The order favors a daily open, edit, send and inspect workflow. Five pairs share a row because they describe the same user action. Sizes estimate the work to close the gap. Small means under an hour, middle means a bounded change, big means work across several areas.

| Rank | ID | Verdict | What a Bruno user loses | Original file and line | Size |
| --- | --- | --- | --- | --- | --- |
| 1 | 04:67, 06:58 | missing | Cannot send a scratch request before creating or opening a collection. | `C/StartPage/index.js:24`<br>`E/services/transient/index.js:26` | big |
| 2 | 05:74 | part | Cannot extract matching parts of a JSON response with JSONPath. | `C/ResponsePane/QueryResult/QueryResultFilter/index.js:32` | big |
| 3 | 04:66, 06:43 | part | No draft list with Save All when closing tabs or quitting. Cancel first to save. | `A/providers/App/ConfirmAppClose/SaveRequestsModal/index.js:422`<br>`E/index.js:434` | middle |
| 4 | 05:51 | part | Must enter multipart paths by hand. No multi-file browser, chips or relative path conversion. | `C/RequestPane/MultipartFormParams/index.js:11` | middle |
| 5 | 04:93 | part | Search cannot jump to a request in another collection of the same workspace. | `C/GlobalSearchModal/index.js:3` | big |
| 6 | 05:45 | part | Cannot resize or sort columns, drag rows or edit row descriptions. | `C/EditableTable/index.js:9` | big |
| 7 | 05:54 | part | Cannot explicitly refresh a token or inspect its decoded JWT. | `C/RequestPane/Auth/OAuth2/Oauth2TokenViewer/index.js:69` | middle |
| 8 | 04:63 | missing | Cannot copy and paste a request or folder into another folder. | `C/Sidebar/Collections/Collection/CollectionItem/CollectionItemRow/index.jsx:759` | middle |
| 9 | 04:69 | part | Cannot manage, rename or remove workspaces from a central list. | `C/ManageWorkspace/index.js:28` | big |
| 10 | 04:77, 06:53 | part | No standalone environment export, color picker, list search or bulk delete. | `C/Environments/EnvironmentSettings/index.js:45`<br>`E/ipc/collection.js:1035` | middle |
| 11 | 05:48 | part | Cannot autocomplete headers and MIME types or toggle individual runtime header rows. | `C/RequestPane/RequestHeaders/index.js:184` | middle |
| 12 | 04:79 | part | Must edit collection and workspace dotenv files outside the app. | `C/Environments/DotEnvFileEditor/index.js:12` | middle |
| 13 | 05:87 | part | Cannot drag a custom execution order or reset the selection and order. | `C/RunnerResults/RunConfigurationPanel/index.jsx:76` | middle |
| 14 | 04:91 | part | Editing another tab delays autosave. Environment drafts need manual saving. | `A/providers/ReduxStore/middlewares/autosave/middleware.js:142` | middle |
| 15 | 04:84 | part | Cannot maintain an app-wide client certificate list. | `E/store/preferences.js:33` | middle |
| 16 | 05:52 | part | No file browser or missing-file warning before sending a file body. | `C/RequestPane/FileBody/index.js:9` | middle |
| 17 | 04:60 | missing | Cannot select and delete, remove or expand groups of rows. | `C/Sidebar/Collections/index.js:27` | big |
| 18 | 06:48 | part | No default workspace registry or reopening several workspaces at startup. | `E/store/default-workspace.js:17` | big |
| 19 | 05:35 | part | Cannot expand a single table value into a multiline editor. | `C/MultiLineEditor/index.js:23` | middle |
| 20 | EX:20 | part | Must unpack a Bruno workspace before import. | `E/ipc/workspace.js:415` | middle |
| 21 | EX:03 | missing | Cannot export a workspace and its environments as one ZIP. | `E/ipc/workspace.js:353` | middle |
| 22 | 05:31 | missing | Cannot turn selected request or response text into a scoped variable. | `C/SetAsVariablePopover/index.js:18` | middle |
| 23 | 06:50 | part | Cannot move items across roots or rename the display name and filename separately. | `E/ipc/collection.js:1164` | big |
| 24 | 04:61 | part | Cannot drag requests between collections. | `A/utils/collections/index.js:1693` | big |
| 25 | 05:27 | part | Switching ordinary editor sections can reset undo, selection, folds and position. | `C/CodeEditor/state-persistence.js:89` | middle |
| 26 | EX:01 | part | Cannot revert a tab or close others, saved tabs, or tabs on one side. | `C/RequestTabs/RequestTab/index.js:859` | middle |
| 27 | 04:62 | part | No Ignore, Info, Reveal or New App commands on tree rows. | `C/Sidebar/Collections/Collection/CollectionItem/CollectionItemRow/index.jsx:595` | middle |
| 28 | 04:64 | part | Each opened request stays open. No reusable preview tab. | `A/providers/ReduxStore/slices/tabs.js:146` | middle |
| 29 | 05:61 | missing | Cannot switch to the raw request file to edit unsupported fields. | `C/FileEditor/index.js:16` | big |
| 30 | 05:59 | part | Cannot set request tags or enable App in Settings. | `C/RequestPane/Settings/index.js:119` | middle |
| 31 | 05:73 | part | Cannot force JSON, XML, HTML or JS interpretation or view the body in Base64. | `C/ResponsePane/QueryResult/index.js:125` | middle |
| 32 | 06:54 | part | GUI requests do not load variables added only by login shell startup files. | `E/store/shell-env-state.js:1` | middle |
| 33 | 05:75 | part | No tree with paged children, copy by node and XML error banner. | `C/ResponsePane/QueryResult/QueryResultPreview/XmlPreview/index.js:98` | big |
| 34 | 06:44 | missing | A second executable launch has no app-level handoff to the first window. | `E/index.js:204` | middle |
| 35 | 05:55 | missing | No inline alert when typing a credential or referencing a non-secret variable. | `C/SensitiveFieldWarning/index.js:10` | middle |
| 36 | 05:80 | part | Cannot filter by call origin or jump to a script from its network entry. | `C/ResponsePane/Timeline/buildEntries.js:4` | middle |
| 37 | 04:81 | part | No collection-wide list of proto files or import paths. | `C/CollectionSettings/Settings/index.js:47` | middle |
| 38 | 05:65 | part | Cannot add custom proto import directories in the gRPC flow. | `C/CollectionSettings/Protobuf/index.js:113` | middle |
| 39 | 05:53 | part | Cannot inspect the exact parent and inherited sign-in fields in place. | `C/RequestPane/Auth/index.js:17` | middle |
| 40 | 05:83 | part | No jump from a failure to its script line or complete unresolved-name list. | `C/ResponsePane/ResponseErrorsCard/ErrorDetails/index.js:21` | middle |
| 41 | 04:72, 06:64 | part | Cannot choose a branch or SSH identity before cloning. | `C/Sidebar/CloneGitRespository/index.js:513`<br>`E/ipc/git.js:58` | middle |
| 42 | 04:87 | part | No equivalent keys for workspace save or tree clipboard. New creates a collection. | `A/providers/Hotkeys/index.js:285` | middle |
| 43 | 06:60 | part | Scan is limited to a chosen folder and six levels. No whole-machine or cloud-aware scan. | `E/services/collection-scan/scan.js:14` | middle |
| 44 | 05:63 | part | No jump to schema docs directly from an editor reference. | `C/RequestPane/QueryEditor/index.js:129` | middle |
| 45 | 04:83 | part | Cannot set global protocol, preview limit, font or default folder, or clear caches. | `C/Preferences/General/index.js:405` | middle |
| 46 | EX:05 | missing | Cannot clone the entire local collection from its menu. | `C/Sidebar/Collections/Collection/CollectionRow/index.jsx:469` | middle |
| 47 | 04:71 | part | Cannot connect or disconnect a collection remote from its workspace. | `E/ipc/workspace.js:661` | middle |
| 48 | EX:06 | missing | Cannot generate collection documentation from the window. | `C/Sidebar/Collections/Collection/CollectionRow/index.jsx:514` | middle |
| 49 | 04:58 | part | Cannot expand several collections or examples side by side in the tree. | `A/utils/collections/flattenSidebarTree.js:155` | big |
| 50 | 04:53 | part | Runner and settings overlays cannot stay open as independent tabs. | `C/RequestTabPanel/index.js:435` | big |
| 51 | 06:46 | part | Bruno preferences are not merged or migrated on first use. | `E/store/preferences.js:425` | middle |
| 52 | 05:32 | missing | Editor links do not open externally or seed a new request. | `A/utils/codemirror/linkClickHandler.js:16` | middle |
| 53 | 05:86 | part | Cannot generate code for a saved example. Try sends in place. | `C/Sidebar/Collections/Collection/CollectionItem/ExampleItem/index.js:190` | middle |
| 54 | 05:29 | part | No completion catalogue for OS names and OAuth tokens. | `A/utils/codemirror/brunoVarInfo.js:178` | middle |
| 55 | 04:76 | part | No drag-in or remembered search locations in the open flow. | `C/OpenCollectionModal/index.js:27` | middle |
| 56 | 06:70 | part | Cannot reveal the selected file in Finder. | `E/ipc/collection.js:2549` | small |
| 57 | 05:62 | part | Query and variables share one editor instead of independently sized panes. | `C/RequestPane/GraphQLRequestPane/index.js:9` | middle |
| 58 | 04:78 | part | Cannot save secret rows separately from ordinary variables. | `C/EnvironmentVariablesTable/index.js:52` | middle |
| 59 | 05:78 | part | Must save PDF or media and open manually. No confirmed handoff. | `C/ResponsePane/QueryResult/QueryResultPreview/index.js:89` | middle |
| 60 | 04:68, 05:41 | part | Cannot drag a pane shut or keep a different split per tab. | `C/RequestTabPanel/index.js:59`<br>`C/RequestTabPanel/index.js:135` | middle |
| 61 | 05:77 | part | HTML source is visible but no confirmed external preview button. | `C/ResponsePane/QueryResult/QueryResultPreview/HtmlPreview.js:46` | small |
| 62 | EX:04 | missing | Membership changes do not move the collection folder into the workspace. | `E/ipc/collection.js:346` | middle |
| 63 | 04:70 | part | No workspace-wide statistics or shared Markdown page. | `C/WorkspaceHome/WorkspaceOverview/index.js:114` | middle |
| 64 | 05:82 | part | No clear-current-response command for HTTP. | `C/ResponsePane/ResponsePaneActions/index.js:48` | small |
| 65 | 05:34 | part | Missing alternate Enter, newline markers and general password reveal. | `C/SingleLineEditor/index.js:76` | middle |
| 66 | EX:09 | part | No URL input on the standalone API spec page. | `E/ipc/apiSpec.js:202` | middle |
| 67 | 05:85 | part | Cannot inspect a gRPC timeline in its response panel. | `C/ResponsePane/GrpcResponsePane/index.js:33` | middle |
| 68 | 05:56 | part | No invalid-name feedback next to a request variable. | `C/RequestPane/Vars/VarsTable/index.js:65` | small |
| 69 | 05:44 | part | Script and test failures have no red dots on their source tabs. | `C/RequestPane/HttpRequestPane/index.js:113` | small |
| 70 | 04:94 | part | Cannot paste a raw Set-Cookie line in the cookie editor. | `C/Cookies/ModifyCookieModal/index.js:98` | small |
| 71 | 04:73 | part | Cannot review a request diff by section with unchanged sections collapsed. | `C/Git/VisualDiffViewer/VisualDiffContent/index.js:46` | middle |
| 72 | EX:18 | missing | No configurable large-response warning before rendering. | `C/ResponsePane/LargeResponseWarning/index.js:82` | middle |
| 73 | 04:88 | part | No library of 22 light and dark variants. | `A/themes/index.js:20` | middle |
| 74 | 05:76 | part | No magic detection for SVG, AVIF, BMP, TIFF or ICO. | `A/utils/response/index.js:237` | middle |
| 75 | 05:49 | part | Can read SPARQL but cannot select it for a new body. | `C/BodyModeSelector/index.js:21` | small |
| 76 | 05:90 | part | Cannot start AI generation from the original preset prompts. | `C/AIAssist/index.js:13` | middle |
| 77 | 05:21 | part | Bracket pairs do not close or highlight automatically. | `C/CodeEditor/index.js:82` | middle |
| 78 | 06:57 | part | History stops at 20 and flags inaccessible folders without pruning deleted ones. | `E/services/recent-collections/index.js:7` | small |
| 79 | 04:86 | part | Cannot choose automatic AI completion triggers or several independently configured profiles. | `C/Preferences/AI/index.js:49` | middle |
| 80 | EX:16 | part | No saved list of named endpoints or separate completion model. | `C/Preferences/AI/index.js:31` | middle |
| 81 | 05:28 | part | URL parameters and prompts lack distinct syntax colors. | `A/utils/common/codemirror.js:19` | middle |
| 82 | 05:64 | part | Cannot drag the query builder to a preferred width. | `C/RequestPane/GraphQLRequestPane/index.js:109` | small |
| 83 | EX:02 | missing | Cannot sort or rearrange the workspace member list. | `C/Sidebar/Sections/CollectionsSection/index.js:110` | middle |
| 84 | 05:91 | part | Chat cannot pop out, resize or restore earlier conversations after quitting. | `C/AiChatSidebar/index.js:148` | middle |
| 85 | 04:65 | part | Overflow uses a list, with no preview styling or incremental strip scrolling. | `C/RequestTabs/RequestTab/index.js:687` | middle |
| 86 | 05:25 | part | No hover explanation on a gutter error marker. | `C/CodeEditor/index.js:26` | small |
| 87 | 05:50 | part | Formatting requires a button instead of the usual shortcut. | `C/RequestPane/RequestBody/RequestBodyMode/index.js:96` | small |
| 88 | EX:24 | part | No separate redaction switches for headers, variables, body and response. | `C/Preferences/AI/index.js:52` | middle |
| 89 | 04:54 | part | Cannot pin a workspace or return Home from the title bar. | `C/AppTitleBar/index.js:179` | middle |
| 90 | EX:07 | part | Cannot choose a different filename during a rename. | `C/Sidebar/Collections/Collection/CollectionItem/RenameCollectionItem/index.js:72` | small |
| 91 | 05:22 | part | Missing JS, SQL, shell and generated-client syntax coloring. | `A/utils/codemirror/setup.js:37` | middle |
| 92 | EX:17 | missing | Cannot inspect or refresh the system proxy or manually refresh PAC. | `C/Preferences/ProxySettings/index.js:427` | middle |
| 93 | 05:79 | part | Headers stop at 500 visible rows and do not have their own saved scroll offset. | `C/ResponsePane/ResponseHeaders/index.js:9` | middle |
| 94 | EX:15 | missing | Cannot check a provider connection before starting a generation. | `C/Preferences/AI/ProviderCard.js:108` | small |
| 95 | 06:47 | missing | A new user gets no ready-to-send sample collection. | `E/app/onboarding.js:24` | small |
| 96 | 06:42 | part | No restoration of window position or maximized state. | `E/store/window-state.js:16` | middle |
| 97 | 04:55 | part | No native Open Recent, Clear Recent, Force Quit or About commands in our menu definitions. | `E/app/menu-template.js:18` | middle |
| 98 | 04:57 | part | Dragging the sidebar cannot collapse it and the size limits differ. | `C/Sidebar/index.js:23` | small |
| 99 | 04:56 | part | No direct status-bar theme picker or version label. | `C/StatusBar/index.js:90` | small |
| 100 | 04:59 | part | Matching App files clutter filtered results. | `A/utils/collections/flattenSidebarTree.js:113` | small |
| 101 | 04:103 | part | No local changelog or edition screen. | `C/ChangelogTab/index.js:13` | small |

## Corrections and omissions in docs/differences.md

| Row or topic | Correction or missing detail |
| --- | --- |
| D414 | Clarify the two scans. The 4,096 check belongs to exchange/inspect:13 for import. Discover uses main:685, pkg/collection/discover/walk:18 and search/update:38, with six levels and no matching result cap there. |
| D320 | Bruno also imports workspace ZIPs (E/ipc/workspace.js:415). Our importer needs workspace.yml in a folder. Failed members can be omitted with a report. See pkg/collection/exchange/workspace/bring_tests:37. |
| D30–31 | Add the incompatible disabled-row marker. Bruno reads //, W/table/format:13,47 reads ~ followed by a space. Pasting a disabled Bruno line does not disable it here. |
| D33 | Add the window-wide autosave deadline, 200 ms minimum, environment exception and preservation of externally deleted drafts. See shell/settings:47 and shell/outside_tests:58. |
| D53–55, D397 | Add New Collection on Cmd-N, missing workspace save and tree clipboard commands, and the lack of a native Recent submenu. Distinguish File shortcuts from the start page. |
| D57–62 | Add the unavailable manual refresh and token viewer. Automatic refresh and Get new token are separate controls in request/auth/oauth and request/http/access. |
| D140–145 | Add the absent timeline origin filter and source jump. Search is scoped to one collection and scans selected fields on demand instead of a persistent full-text index. |
| D177–179, D316, D419 | Spell out that the environment page lacks separate secret saves, color editing and standalone export. The app inherits process variables without a login-shell bootstrap. |
| D314–315, D420–422 | Add missing scratch storage, default workspace registry, pin, member sort and workspace export. Recents keep 20, with at most eight nonmembers on the switcher. |
| D357, D417 | Clarify that existing App code is editable. The request picker conditionally shows App. There is no New App command or enable-App setting. |
| D359, D387–389 | Add the single endpoint profile, no provider test button, fixed chat width, missing prompt presets and differences in redaction controls. |
| D416, D418 | Mention the lack of an automatic first-run example. The sample in catalog/fake:6 is used by the measurement setup, not normal launch. |
| D423–424 | Add the Thai-only support labels, no changelog or edition page, and one toast slot replacing the previous message regardless of ID. |
| D426–429 | Add the absent global client identities, manual proxy refresh and view-before-preview warning. The zoom range is documented. |
| D440–441 | Add lost editor state on section switches, automatic long-line handling and missing bracket pairing. Fold and regex differences are already recorded. |
| No row · close and layout | Record cancel/discard for general draft close, separate Save All, replacement of preview tabs, absent tab context commands, shared split sizes and different sidebar limits. |
| No row · request editing | Record typed file paths, table controls, raw file editing, SPARQL picker, request tags, inherited fields and missing header completion. See 05:45–61. |
| No row · response viewing | Record missing JSONPath, tree and Base64 views, image signatures, 500 visible headers and no clear-current-response command. Q16 external handoff is still absent. |
| No row · app services | Record no second-process focus handoff or preferences migration and dated-cookie Keychain storage with a three-second worker delay. See 06:44–55. |
| No row · additional actions | Record no runner drag/reset, window documentation export, local whole-collection clone or in-place spec-to-collection shortcut. File import remains available. |

## Full table

| ID | Feature | Verdict | Where |
| --- | --- | --- | --- |
| 04:53 · U06 | Window and tab routing | part | shell/view:140 and tabs/state route requests and settings. Runner, Git, specs and preferences are overlays. No workspace or changelog tab. · `C/RequestTabPanel/index.js:435` |
| 04:54 · U06 | Title bar | part | shell/view:7 and shell/menu switch collections. No pinned workspace list or Home button. · `C/AppTitleBar/index.js:179` |
| 04:55 · U06 | macOS menus | part | shell/bar:24 → command dispatcher. No native Open/Clear Recent, Force Quit or About Bruno entries. · `E/app/menu-template.js:18` |
| 04:56 · U06 | Status bar | part | shell/view:37 has Cookies and Devtools. No version or theme picker here. Search and preferences moved. · `C/StatusBar/index.js:90` |
| 04:57 · U08 | Sidebar resizing | part | request/view:7 and request/update clamp at 180 and reserve 420. No 220–600 range or drag below 150 to hide. · `C/Sidebar/index.js:23` |
| 04:58 · U08 | Collection tree | part | sidebar/state and sidebar/view virtualize one tree. No multi-root lazy expansion or HTTP example children. See D314. · `A/utils/collections/flattenSidebarTree.js:155` |
| 04:59 · U08 | Sidebar filter | part | sidebar/state refresh finds folded items but also includes matching App files. Bruno hides them. · `A/utils/collections/flattenSidebarTree.js:113` |
| 04:60 · U08 | Multi-select and bulk actions | missing | sidebar/state has one current row. Cannot remove, expand or delete selected groups together. · `C/Sidebar/Collections/index.js:27` |
| 04:61 · U08 | Drag and reorder | part | sidebar/view:53 → sidebar/move only within one tree. No cross-collection drop. Folder edge zones are 5 pt. · `A/utils/collections/index.js:1693` |
| 04:62 · U09 | Row context menus | part | shell/menu → change supports CRUD below root. No Ignore, Info, Reveal, New App or root Clone action. · `C/Sidebar/Collections/Collection/CollectionItem/CollectionItemRow/index.jsx:595` |
| 04:63 · U08 | Item clipboard | missing | shell/menu only duplicates in place. Cannot copy a folder or request then paste at a chosen destination. · `C/Sidebar/Collections/Collection/CollectionItem/CollectionItemRow/index.jsx:759` |
| 04:64 · U07 | Preview and reopen | part | tabs/state open deduplicates and tabs/update reopens. No replaceable preview or promotion on edit. · `A/providers/ReduxStore/slices/tabs.js:146` |
| 04:65 · U07 | Tab strip | part | tabs/view supports drag and middle click, shell/update_tests:158. Overflow list replaces scrolling. No italic preview. · `C/RequestTabs/RequestTab/index.js:687` |
| 04:66 · U07 | Close multiple drafts | part | shell/update:34 → notice/view:40 offers discard or back. No ordered draft list with Save All in that dialog. · `A/providers/App/ConfirmAppClose/SaveRequestsModal/index.js:422` |
| 04:67 · U07 | Untitled requests | missing | shell/menu creates under a collection. Cannot try a scratch request before choosing where to save it. · `C/StartPage/index.js:24` |
| 04:68 · U06 | Request and response divider | part | request/view:12 → W/split/divider uses 160 or 80 minima. No edge collapse or reopen. Size shared across tabs. · `C/RequestTabPanel/index.js:59` |
| 04:69 · U10 | Manage workspaces | part | shell/collections:32 and shell/menu can create from parent, import and change members. No workspace registry, rename or removal UI. D315/422. · `C/ManageWorkspace/index.js:28` |
| 04:70 · U10 | Workspace overview and docs | part | shell/collections lists members. No totals, quick actions or workspace Markdown. D420. · `C/WorkspaceHome/WorkspaceOverview/index.js:114` |
| 04:71 · U10 | Workspace Git remotes | part | shell/collections:21,68 shows absent members and fetches known remotes. Cannot attach or detach a member remote here. D421. · `E/ipc/workspace.js:661` |
| 04:72 · U10 | Clone Git repository | part | shell/menu → git/clone_view has progress and stop, uses default branch and configured identity. No branch or SSH key picker. D196. · `C/Sidebar/CloneGitRespository/index.js:513` |
| 04:73 · U12 | Visual request diff | part | git/diffs and openapi/sync/review show changes. No collapsible before and after viewer by URL, params, headers, auth and body. · `C/Git/VisualDiffViewer/VisualDiffContent/index.js:46` |
| 04:74 · U10 | Start page | other | shell/view → start/view. Start with a collection, then add requests. D416. shell/share_tests:82 · `C/StartPage/index.js:24` |
| 04:75 · U10 | Welcome wizard | other | shell/view:149 goes straight to start/view. Theme in settings and location at creation. D418 · `C/WelcomeModal/index.js:11` |
| 04:76 · U10 | Open collection dialog | part | start/view, start/discover and shell/menu split recents, scan, folder, import and Git. No drop or saved search locations. D413–415. · `C/OpenCollectionModal/index.js:27` |
| 04:77 · U11 | Collection and global environments | part | shell/menu → environment/update supports switch, copy, import and extends. No list search, color picker, multi-delete or standalone export. D316/419. · `C/Environments/EnvironmentSettings/index.js:45` |
| 04:78 · U11 | Typed environment rows | part | environment/view → variables/rows uses one table with Secret as a type. Cannot save variables and secrets separately. · `C/EnvironmentVariablesTable/index.js:52` |
| 04:79 · U11 | Dotenv editor | part | catalog/disk:180 reads .env for sends. No create, edit, raw and table switch or delete screen for these files. D419. · `C/Environments/DotEnvFileEditor/index.js:12` |
| 04:80 · U11 | Separate secret storage | there | environment/update → catalog/environments and catalog/secrets → pkg/mac/keychain/keychain. catalog/environment_order_tests:4 · `E/store/env-secrets.js:25` |
| 04:81 · U12 | Collection settings | part | shell/defaults_view → collection/view and collection/form have seven pages, presets and certificates. No collection protobuf configuration editor. · `C/CollectionSettings/Settings/index.js:47` |
| 04:82 · U12 | Folder settings | there | shell/menu → shell/defaults_view → collection/view:11 and collection/form for tags. shell/defaults_tests:104 and shell/defaults_send_tests:21 · `C/FolderSettings/index.js:40` |
| 04:83 · U13 | Preferences pages | part | settings/view and settings/values lack cache clearing, font controls, preview ceiling, default location and global HTTP version. D423/426–429. · `C/Preferences/General/index.js:405` |
| 04:84 · U13 | Proxy and client certificates | part | settings/proxy supports custom, system and PAC. Client identities only in collection/form, no app-wide list. · `E/store/preferences.js:33` |
| 04:85 · U13 | Shortcut recorder | other | settings/keys → shortcut/keys. Cmd required, conflicting bindings transfer. D53–54. settings/fixed_keys_tests:29 · `C/Preferences/Keybindings/index.js:160` |
| 04:86 · U13 | AI preferences | part | settings/assistant_view → settings/assistant. Single profile, no per-category redaction switches or automatic trigger modes. D359–361/387–388. · `C/Preferences/AI/index.js:49` |
| 04:87 · U13 | Keyboard commands | part | shortcut/command → shell/bar. No Save Workspace or sidebar item copy and paste. New creates a collection. Terminal and Open differ. D55. · `A/providers/Hotkeys/index.js:285` |
| 04:88 · U02 | Theme variants | part | shell/view:131 selects two W/theme/palette schemes plus system following. No 22-theme library or variant selection. D428. · `A/themes/index.js:20` |
| 04:89 · U13 | Support language | other | start/support provides direct Thai labels and links in place of English translation keys. D423 omits the language change. · `C/Preferences/Support/index.js:22` |
| 04:90 · U14 | Restore previous screen | other | shell/route → session/state stores paths, tabs, environments and geometry per session, one live collection. D314/403. shell/jobs_tests:34 · `A/utils/snapshot/index.js:54` |
| 04:91 · U14 | Autosave | part | shell/settings:47 uses one deadline for dirty tabs. Environment drafts lack independent timers. Minimum 200 ms. D33. · `A/providers/ReduxStore/middlewares/autosave/middleware.js:142` |
| 04:92 · U14 | Watch external edits | there | main:165 → shell/outside reconciles changes, deletion and dirty files. shell/outside_tests:15,33 · `A/providers/App/useIpcEvents.js:99` |
| 04:93 · U15 | Global search | part | shell/bar → search/work searches the active collection. Cannot find a request in a different workspace member without switching. D144–145. · `C/GlobalSearchModal/index.js:3` |
| 04:94 · U15 | Cookie manager | part | shell/view → cookie/view and cookie/update edit fields, search and clear domains. No raw Set-Cookie input. D52. · `C/Cookies/ModifyCookieModal/index.js:98` |
| 04:95 · U15 | News inbox | not wanted | Plan Q9 rules out the feed. Local notices only, D424. · `E/ipc/notifications.js:22` |
| 04:96 · U16 | Console and Network | other | shell/view → shell/devtools → devtools/network and devtools/console. Bounded redacted logs. D397–402/405. shell/devtools_tests:33 · `C/Devtools/index.js:1` |
| 04:97 · U16 | Terminal sessions and cwd | there | shell/menu → shell/terminal → terminal/process. shell/terminal_tests:8,70, terminal/update_tests:20 · `E/ipc/terminal.js:26` |
| 04:98 · U16 | Performance panel | other | shell/devtools → devtools/performance and devtools/samples. Foreground one-second sampling. D404. devtools/samples_tests:3 · `E/app/system-monitor.js:67` |
| 04:99 · U15 | Sandbox choice | other | collection/form → shell/trust gates Lua by folder. Plan Q20, D11/425. shell/trusted_scripts_tests:24,45 · `C/SecuritySettings/JsSandboxMode/index.js:31` |
| 04:100 · U15 | Share collection | other | shell/menu → exchange/share and exchange/sharing. Native ZIP, Postman or OpenAPI. Plan §3 and D406–407. shell/share_tests:144 · `C/ShareCollection/index.js:16` |
| 04:101 · U15 | Single or bulk YAML migration | not wanted | Plan §3 file decision and §7 preamble exclude writing Bruno YAML. D7 · `E/ipc/yml-migration.js:683` |
| 04:102 · U03 | Toast replacement | other | notice/update:26 → notice/view. One serial-protected slot, no per-ID stack. D absent. notice/update_tests:3 · `A/providers/ReduxStore/middlewares/autosave/middleware.js:112` |
| 04:103 · U15 | Telemetry, news, editions and Help | part | start/support has help links. No bundled changelog or Golden Edition page. Telemetry excluded by Q9. D423–424. · `C/ChangelogTab/index.js:13` |
| 05:21 · U1 | Editor core | part | request/http/editor → W/editor/core/keys and W/editor/core/edit/indent. Selection, wrap and undo work. No automatic bracket pairs or pair matching. · `C/CodeEditor/index.js:82` |
| 05:22 · U2 | Language colors | part | request/http/editor:33 and response/body/page select grammars. No JS, shell or SQL mode or client-specific coloring across generated code. · `A/utils/codemirror/setup.js:37` |
| 05:23 · U3 | Find and replace | other | shell/bar → request/http/find:67 → W/editor/tools/pattern. PCRE and bounded replace-all differ, D441. shell/find_tests:35 · `C/CodeMirrorSearch/index.js:301` |
| 05:24 · U3 | Fold and unfold | other | request/http/editor:77 → W/editor/core/pane/folding. Counts lines and changes keys, D440. response/body/folds_tests:31 · `C/CodeEditor/index.js:85` |
| 05:25 · U3 | Lint | part | request/http/fault checks JSON, Lua and queries with clickable diagnostics. No Bruno gutter hover tooltip. · `C/CodeEditor/index.js:26` |
| 05:26 · U3 | Long lines | other | W/editor/core/store/chunk and W/editor/core/pane/ink bound visible work automatically. No manual degraded-mode switch. D absent. · `A/utils/common/long-lines.js:1` |
| 05:27 · U1 | Per-document view state | part | request/http/messages:41 keeps named message editors. Switching ordinary body, script and docs rebuilds the editor, losing caret, folds and undo. · `C/CodeEditor/state-persistence.js:89` |
| 05:28 · U4 | Variable colors | part | W/input/field:53 and W/editor/core/tint/names mark templates. Missing distinct URL colon parameters and prompt styling. · `A/utils/common/codemirror.js:19` |
| 05:29 · U4 | Completion | part | shell/assist:23 offers scopes, fake data, .env and script calls. No full OS environment or OAuth token catalogue. shell/completion_focus_tests:76. · `A/utils/codemirror/brunoVarInfo.js:178` |
| 05:30 · U4 | Variable card | held out | shell/assist → W/assist/view offers scope and masked suggestions. variables/panel/view is separate. U21 held out. D177–178 cover panel only. · `A/utils/codemirror/brunoVarInfo.js:114` |
| 05:31 · U4 | Set selection as variable | missing | W/editor/core/pointer and response/body/state have no selection-to-scope action on request or response text. · `C/SetAsVariablePopover/index.js:18` |
| 05:32 · U4 | Click URLs in editors | missing | W/editor/core/pointer selects text. No Cmd-click external URL or response link to scratch request. Docs links are separate. · `A/utils/codemirror/linkClickHandler.js:16` |
| 05:33 · U21 | AI ghost completion | other | shell/bar Complete → ai/update and ai/receive. Requested explicitly in trusted Lua. D388. ai/ghost_tests:9 · `A/utils/codemirror/aiGhostText.js:1` |
| 05:34 · U5 | Single-line input | part | request/http/address → W/input/field supports names and masking. No general Alt-Enter, newline markers or per-secret eye there. · `C/SingleLineEditor/index.js:76` |
| 05:35 · U5 | Expanded cell editor | part | W/table/view uses a field or whole-table Bulk. No expandable multiline editor for one value. · `C/MultiLineEditor/index.js:23` |
| 05:41 · U7 | Request tab layout | part | shell/view → request/view and request/state use one split for all tabs. No per-tab edge collapse and restore. See 04:68. · `C/RequestTabPanel/index.js:135` |
| 05:42 · U8 | HTTP and GraphQL URL actions | there | request/http/address:36 and picker:3 → shell/bar for Save and Code, shell/sender for Send. request/http/update_tests:36, shell/bar_tests:41 · `C/RequestPane/QueryUrl/index.js:37` |
| 05:43 · U8 | Paste cURL | other | shell/pasting → request editor with undo, credential and option handling differ. D25–29. shell/pasting_tests:5 · `C/RequestPane/QueryUrl/index.js:106` |
| 05:44 · U7 | HTTP sections | part | request/http/picker:5 and sections:39 show counts, no per-section error marks. App only for existing content or enabled requests. · `C/RequestPane/HttpRequestPane/index.js:113` |
| 05:45 · U6 | Key/value table | part | request/http/grid → W/table/state and view allow buttons to move rows. No drag, resize, sort or editable description column. · `C/EditableTable/index.js:9` |
| 05:46 · U6 | Bulk edit | other | W/table/format writes ~ for disabled rows and quotes special text. Row matching preserves descriptions. D30–31 omit syntax. request/http/bulk_tests:31 · `A/utils/common/bulkKeyValueUtils.js:5` |
| 05:47 · U8 | Query and path params | there | request/http/address → grid:59 and query, path names read-only. request/http/url_sync_tests:75 and request/http/address_tests:19 · `C/RequestPane/QueryParams/index.js:136` |
| 05:48 · U8 | Header helpers | part | request/http/inherited shows upper scopes and settings:86 takes omit names. No runtime row toggles or header and MIME completion. · `C/RequestPane/RequestHeaders/index.js:184` |
| 05:49 · U8 | Body mode picker | part | request/http/picker:4 omits SPARQL although editor:14 can read it. Cannot select that mode. · `C/BodyModeSelector/index.js:21` |
| 05:50 · U8 | Prettify body | part | request/http/fault:165 formats JSON and XML via button. Missing dedicated prettify shortcut in shortcut/command. · `C/RequestPane/RequestBody/RequestBodyMode/index.js:96` |
| 05:51 · U8 | Multipart upload | part | request/http/rows:51 joins typed paths with a separator. No multi-file picker, chips, MIME suggestion or automatic relative path on selection. · `C/RequestPane/MultipartFormParams/index.js:11` |
| 05:52 · U8 | File body | part | request/http/grid:131 and rows:54 allow typed paths and a selected file. No browse control or early missing-file warning. · `C/RequestPane/FileBody/index.js:9` |
| 05:53 · U9 | Twelve auth modes | part | request/http/access:14 shows the inherited scheme only. No read-only effective form naming the exact parent. request/http/tabs_tests:128. · `C/RequestPane/Auth/index.js:17` |
| 05:54 · U9 | OAuth controls | part | request/http/access:37 and response/signin/view offer Get, Clear, cancel and lifetime. No manual Refresh button or token and decoded JWT viewer. · `C/RequestPane/Auth/OAuth2/Oauth2TokenViewer/index.js:69` |
| 05:55 · U9 | Sensitive-field warning | missing | request/auth/view masks input. No warning for a literal or non-secret reference and no inline move-to-variable prompt. D431. · `C/SensitiveFieldWarning/index.js:10` |
| 05:56 · U10 | Pre and post variables | part | request/http/variables:15 → variables/rows stores values and expressions. No invalid-name message in request rows. · `C/RequestPane/Vars/VarsTable/index.js:65` |
| 05:57 · U10 | Assertions | there | request/http/grid → rows:84 and picker store expression, operator and expected value. request/http/tabs_tests:58 and shell/script_contract_tests:50 · `C/RequestPane/Assertions/index.js:34` |
| 05:58 · U10 | Script and Tests | other | request/http/editor navigates functions in one Lua document. D8/117. request/http/tabs_tests:25 and request/http/secret_tests:70 · `C/RequestPane/Script/index.js:18` |
| 05:59 · U8 | Request settings | part | request/http/settings:5 exposes redirects, encoding and timeout. No per-request tag editor or enable-App toggle. · `C/RequestPane/Settings/index.js:119` |
| 05:60 · U8 | Prompt variables | there | shell/asking → variables/ask/ask → shell/sender. shell/asking_tests:19,38 and shell/question_sheet_tests:42 · `C/RequestPane/PromptVariables/PromptVariablesModal/index.js:7` |
| 05:61 · U8 | Raw request file mode | missing | shell/text_files:4 handles App and module files only. Cannot edit the entire request file as text in the app. · `C/FileEditor/index.js:16` |
| 05:62 · U15 | GraphQL pane | part | request/http/editor and update switch Query and Variables within Body. No independently sized variables pane. · `C/RequestPane/GraphQLRequestPane/index.js:9` |
| 05:63 · U15 | GraphQL schema tools | part | shell/schema and request/http/graph support server, file, completion, checks and formatting. No editor hover-to-docs interaction. D279–280. · `C/RequestPane/QueryEditor/index.js:129` |
| 05:64 · U15 | Query builder and explorer | part | request/graphql/view and update let users tick and search types. No draggable 200–600 width. D277–279. · `C/RequestPane/GraphQLRequestPane/index.js:109` |
| 05:65 · U16 | gRPC request | part | request/grpc/view → shell/grpc has method, file, reflection, sample, stream and grpcurl. No import-directory picker. D345–346/380. X15 excluded. · `C/CollectionSettings/Protobuf/index.js:113` |
| 05:66 · U16 | WebSocket request | other | request/http/messages → shell/socket retains active connection on URL edit until disconnected. D272–275. shell/socket_tests:79 · `C/RequestPane/WsQueryUrl/index.js:63` |
| 05:72 · U11 | Response panel | there | shell/view → response/view:20, waiting, sections and response/update cover status, tabs, cancel and held sends. shell/response_tests:23,73 · `C/ResponsePane/index.js:291` |
| 05:73 · U12 | Choose response format | part | response/body/state offers Pretty, Raw, Hex and Image. No Base64 or explicit JSON, XML, HTML or JS override. · `C/ResponsePane/QueryResult/index.js:125` |
| 05:74 · U12 | Read and filter text | part | response/body/page and tools support find. No JSONPath filter to extract a subset of the returned data. · `C/ResponsePane/QueryResult/QueryResultFilter/index.js:32` |
| 05:75 · U12 | JSON and XML trees | part | response/body/work:41 formats JSON and the editor folds. No paged node tree, node copy or malformed XML preview banner. · `C/ResponsePane/QueryResult/QueryResultPreview/XmlPreview/index.js:98` |
| 05:76 · U12 | Image preview | part | response/body/kind:43 detects PNG, JPEG, GIF and WebP. Missing AVIF, BMP, TIFF, ICO and SVG sniffing. · `A/utils/response/index.js:237` |
| 05:77 · U12 | HTML response | part | response/body/kind → response/body/page shows markup source per goals:108. No Q16 confirmed browser action. · `C/ResponsePane/QueryResult/QueryResultPreview/HtmlPreview.js:46` |
| 05:78 · U12 | PDF, audio and video | part | response/body/kind:35 treats these as binary. Can save, no confirmed Open With action as specified by Q16. · `C/ResponsePane/QueryResult/QueryResultPreview/index.js:89` |
| 05:79 · U11 | Response headers | part | response/view:40,114 renders a scrolling field list with count in sections. Only 500 drawn in response/pane/fields:11. No separate scroll restore. · `C/ResponsePane/ResponseHeaders/index.js:9` |
| 05:80 · U13 | Timeline | part | response/timeline/view and earlier_view expand calls and fetch history. No call-type filter chips or jump to originating script. D140–143. · `C/ResponsePane/Timeline/buildEntries.js:4` |
| 05:81 · U11 | Test results | there | response/view:50 → response/pane/checks and results group checks with status. response/pane/results_tests:86 · `C/ResponsePane/TestResults/index.js:91` |
| 05:82 · U11 | Response actions | part | response/update:259 copies and saves. shell/view flips layout. No standalone Clear Response action for HTTP. · `C/ResponsePane/ResponsePaneActions/index.js:48` |
| 05:83 · U11 | Errors and unresolved variables | part | response/pane/problem and checks show failures. No line jump with highlight or dedicated unresolved-variable list. · `C/ResponsePane/ResponseErrorsCard/ErrorDetails/index.js:21` |
| 05:84 · U14 | WS and SSE stream viewer | other | response/stream/view → update and body viewer provide order, message details and follow. D273–274/303/313. response/stream/stream_tests:34 · `C/ResponsePane/WsResponsePane/WSMessagesList/index.js:200` |
| 05:85 · U14 | gRPC response | part | shell/view:227 → request/grpc/answer:48 has messages, metadata and trailers. No gRPC Timeline tab. X15 excluded. · `C/ResponsePane/GrpcResponsePane/index.js:33` |
| 05:86 · U17 | Response examples | part | shell/examples → request/http/examples stores under 4 MB and tries in place. No code generation from an example. D296–302. shell/examples_tests:91. · `C/Sidebar/Collections/Collection/CollectionItem/ExampleItem/index.js:190` |
| 05:87 · U18 | Runner UI | part | runner/view and runner/state:127 have selection, filters, delay and stop. No manual drag order or Reset action. Independent of D20 scheduling. · `C/RunnerResults/RunConfigurationPanel/index.jsx:76` |
| 05:88 · U19 | Markdown docs | other | request/http/docs → W/prose/view with raw editor. goals:27 replaces rich editing. D154. shell/docs_tests:74 · `C/Documentation/index.js:1` |
| 05:89 · U20 | Generate code | other | shell/code → code/view and code/sample use pkg/convert/code/code:43. 39 named targets, matching the enumerated list despite its stated 40. D80–82. shell/code_tests:4 · `A/utils/codegenerator/targets.js:6` |
| 05:90 · U21 | AI Assist | part | ai/view:28,108 → ai/edits offers section generation and review. No original preset prompt buttons such as Status 200. · `C/AIAssist/index.js:13` |
| 05:91 · U21 | AI chat | part | shell/view → ai/view and update have history and accept and reject. Fixed width, no pop-out, model selected in Settings, no saved chat picker. D359/389. · `C/AiChatSidebar/index.js:148` |
| 05:92 · U7 | App code | other | shell/text_files and request/http/picker:23 edit existing App code. No web preview by Q17. D357. shell/text_files_tests:42 · `C/AppView/index.js:16` |
| 06:42 · P1 | Window, zoom and menus | part | shell/host:7 and shell/route restore size and zoom, no position or maximized state in session/state. Menu omissions at 04:55. D428. · `E/store/window-state.js:16` |
| 06:43 · P8 | Quit with drafts | part | shell/host:12 → shell/update:206 → notice/view. Waits and asks, lacks a combined list and save-on-quit. Individual settings tabs do offer Save. shell/quit_drafts_tests:30. · `E/index.js:434` |
| 06:44 · P1 | Single-instance handoff | missing | main and shell/host have no app lock or second-launch focus handler. Separate executable launches can open independent sessions. · `E/index.js:204` |
| 06:45 · P1 | OAuth URL handoff | other | response/signin/view and shell/update receive pasted URL or localhost instead of bruno scheme. Plan Q13, D57–58. shell/signin_tests:26 · `E/index.js:179` |
| 06:46 · P2 | Preferences persistence | part | settings/values:59 decodes a native record with defaults. No import, deep merge or migration of Bruno preferences. settings/settings_tests:5. · `E/store/preferences.js:425` |
| 06:47 · P5 | First-run sample | missing | main:635 uses Catalog.Disk. The catalog/sample fixture is wired through catalog/fake:6 only. No first-run sample. · `E/app/onboarding.js:24` |
| 06:48 · P5 | Workspace startup | part | shell/collections and pkg/collection/workspace/workspace discover an enclosing workspace. No auto-created default or active-first multi-workspace restore. D314–315. · `E/store/default-workspace.js:17` |
| 06:49 · P4 | Create, open and exchange ZIP | other | shell/menu → exchange/zipped and share, native archive strips Git and private data. D385/406–407. shell/share_tests:144 and pkg/collection/exchange/archive/unpack_tests:26 · `E/ipc/collection.js:2606` |
| 06:50 · P4 | File operations | part | shell/menu and shell/tree handle single-tree rename, move, duplicate, trash and reorder. No cross-root move or separate display and file name edits. · `E/ipc/collection.js:1164` |
| 06:51 · P7 | Mount tree and cache | there | shell/route → catalog/disk → pkg/collection/open/open and pkg/collection/open/index, lazy open by path with item errors. pkg/collection/open/open_tests:51 and shell/search_tests:31 · `E/services/mount/manager.js:73` |
| 06:52 · P7 | Watch and reconcile drafts | other | main:165 → catalog/follow → shell/outside keeps dirty removed files and offers a choice. D33 omits deletion. shell/outside_tests:58 · `E/app/collection-watcher.js:907` |
| 06:53 · P6 | Environment services | part | shell/environments → catalog/environments stores both levels with inheritance and secrets. No standalone environment export or color action. shell/workspace_tests:36. · `E/ipc/collection.js:1035` |
| 06:54 · P6 | Dotenv, shell and system proxy | part | shell/sender:137 layers collection over workspace over main:619 inherited process values. No login-shell environment load for the GUI. settings/proxy uses macOS. · `E/store/shell-env-state.js:1` |
| 06:55 · P3 | Persistent cookies | other | main → cookie/keep writes dated cookies to Keychain, batches server changes for 3 s and flushes at shutdown. D absent. cookie/keep_tests:24,62 · `E/store/cookies.js:9` |
| 06:56 · P8 | Session, tabs and sidebar | other | shell/route → session/store and state, per-collection paths plus dock geometry. D314/403. shell/jobs_tests:34 and shell/devtools_tests:64 · `E/services/snapshot/index.js:131` |
| 06:57 · P8 | Recent collections | part | session/state caps history at 20, shell/collections shows eight nonmembers. start/update flags unavailable folders, without pruning confirmed deletions or retaining 50. · `E/services/recent-collections/index.js:7` |
| 06:58 · P8 | Transient storage | missing | workspace/state and shell/route have no per-process scratch requests or cleanup. No unsaved staging area for work outside collections. · `E/services/transient/index.js:26` |
| 06:59 · P9 | File-content search | other | shell/search → search/work → pkg/collection/search/search scans searchable fields and Lua on demand with cancellation. D144–145 omit index change. pkg/collection/search/search_tests:10,27 · `E/services/search/index.js:69` |
| 06:60 · P10 | Discover collections | part | start/view → shell/search → main:685 → pkg/collection/discover/walk. One selected folder, depth 6, same device. No whole-computer, 32-level or cloud-placeholder handling. D414. · `E/services/collection-scan/scan.js:14` |
| 06:61 · P11 | Request history | other | shell/past → pkg/store/history/history and scratch, session-only bounded disk history. D140–143. shell/past_tests:23 · `E/services/request-logs/index.js:48` |
| 06:62 · P15 | Convert Bruno files to YAML | not wanted | Plan §3 file decision and §7 preamble. One-way import only, D7 · `E/ipc/yml-migration.js:683` |
| 06:63 · P12 | Terminal service | other | shell/menu → terminal/process and work. Multiple login shells with restricted environment. D367–369. shell/terminal_tests:8 and terminal/update_tests:20 · `E/ipc/terminal.js:28` |
| 06:64 · P13 | Git clone and remote service | part | shell/clone → git/clone and pkg/collection/git/transfer. No remote branch and SSH key selection in clone. D196. pkg/collection/git/cancel_tests:31. · `E/ipc/git.js:58` |
| 06:65 · P13 | Status, diff, log, commit, push, pull | there | shell/view → shell/git → git/view, diffs and work. shell/git_tests:125, git/flow_tests:3 and git/daily_tests:4 · `E/utils/git.js:103` |
| 06:66 · P14 | AI provider and generation | other | settings/assistant → shell/ai and ai/work. Preview approval, generation and manual completion. D359–366/387–389. ai/update_tests:61 and ai/ghost_tests:9 · `E/ipc/ai/index.js:208` |
| 06:67 · P14 | Copilot sign-in | held out | X17 expressly held out. Original E/ipc/ai/copilot.js:429,434. No verdict inferred from general AI settings. · `E/ipc/ai/copilot.js:429` |
| 06:68 · P1 | Remote announcements | not wanted | Plan Q9 excludes Bruno news. D424 · `E/ipc/notifications.js:22` |
| 06:69 · P1 | System monitor | other | shell/devtools → devtools/performance:15 and samples. Foreground CPU, memory and uptime. D404. shell/devtools_tests:88 · `E/app/system-monitor.js:84` |
| 06:70 · P1 | Pickers, Finder and links | part | shell/panel supplies native file and folder dialogs and opens links. No Reveal in Finder command for an item. · `E/ipc/collection.js:2549` |
| EX:01 · U07 | Tab context actions | part | tabs/view and shell/bar offer Close and Close All. No Revert, Close Others, Left, Right or Saved. Clone is in the tree. · `C/RequestTabs/RequestTab/index.js:859` |
| EX:02 · U08 | Workspace member order | missing | shell/collections lists members in stored order. Cannot cycle A–Z, Z–A or reorder collections in the workspace. · `C/Sidebar/Sections/CollectionsSection/index.js:110` |
| EX:03 · P5 | Export workspace | missing | shell/menu and exchange/sharing export one collection. No ZIP containing a workspace and its shared environments. · `E/ipc/workspace.js:353` |
| EX:04 · P5 | Move collection into workspace | missing | shell/collections:32 changes membership only. Cannot move the actual folder into a workspace from the menu. · `E/ipc/collection.js:346` |
| EX:05 · U09 | Clone whole collection | missing | shell/menu limits Duplicate to non-root rows. No local root copy dialog with a new destination. · `C/Sidebar/Collections/Collection/CollectionRow/index.jsx:469` |
| EX:06 · U09 | Generate documentation from window | missing | shell/menu and shell/bar offer sharing and code, no collection HTML documentation export dialog. W12 CLI excluded. · `C/Sidebar/Collections/Collection/CollectionRow/index.jsx:514` |
| EX:07 · U09 | Rename item and file separately | part | shell/menu → notice/view has one name. No independent filename override when renaming. · `C/Sidebar/Collections/Collection/CollectionItem/RenameCollectionItem/index.js:72` |
| EX:08 · U10 | API spec files and editor | other | shell/menu → openapi/spec/view and update provide local create, open, save, rename, duplicate, remove, Trash. D390/394–396. openapi/spec/update_tests:26,134 · `E/ipc/apiSpec.js:156` |
| EX:09 · U10 | Spec from URL | part | openapi/spec/state has Pick, New and local Save. Remote fetch in openapi/sync/fetch is for sync. No direct URL action on the spec page. D392. · `E/ipc/apiSpec.js:202` |
| EX:10 · U10 | Generate from a spec | other | shell/exchange → exchange/inspect imports an OpenAPI file into a collection. No shortcut on spec row. D absent. shell/exchange_tests:8 · `C/Sidebar/ApiSpecs/ApiSpecItem/index.js:93` |
| EX:11 · U10 | Try an API endpoint | other | openapi/spec/update:33 → trial creates a request for inspection. Q15 and D391. openapi/spec/window_tests:45 · `E/ipc/apiSpec.js:228` |
| EX:12 · U10 | OpenAPI sync panel | other | shell/menu → shell/sync → openapi/sync/review and work. Explicit conflict decisions, D370–379. openapi/sync/window_tests:23 · `E/ipc/openapi-sync.js:1721` |
| EX:13 · U10 | Mock server and mock responses | other | shell/menu → shell/mock → mock/view and running. One page for instances, responses, rules, test and log. D350–353. shell/mock_window_tests:6 and mock/running_tests:20 · `E/ipc/mock-server/index.js:161` |
| EX:14 · U11 | Variables sidebar | other | shell/view → shell/variables → variables/panel/update. Jump to definition or create in active scope. D177–179. shell/variables_tests:77,102 · `C/VariablesSidebar/index.js:23` |
| EX:15 · U13 | Test AI provider connection | missing | settings/assistant_view saves keys and model. Cannot test the endpoint with Bruno’s dedicated connection check. · `C/Preferences/AI/ProviderCard.js:108` |
| EX:16 · U13 | Multiple AI providers and models | part | settings/assistant keeps a single configuration. No named endpoint array, model list per endpoint or independent completion model. · `C/Preferences/AI/index.js:31` |
| EX:17 · U13 | Inspect and refresh proxy settings | missing | settings/proxy:95 selects system or PAC. No system proxy details, PAC browse or manual refresh command. · `C/Preferences/ProxySettings/index.js:427` |
| EX:18 · U11 | Large response interstitial | missing | response/view → response/body/work prepares immediately. No configurable size gate with an explicit reveal choice. D429. · `C/ResponsePane/LargeResponseWarning/index.js:82` |
| EX:19 · P6 | CLI workspace variable overrides | there | apps/cli/run/options:18 → apps/cli/run/around:15,38 applies shared environment and command-line overrides. apps/cli/run/around_tests:28 · `L/commands/run.js:144` |
| EX:20 · U10 | Import a Bruno workspace ZIP | part | shell/menu → catalog/imports:8 → pkg/collection/exchange/workspace/bring imports unpacked folders only. Unreadable members can be skipped. D320. · `E/ipc/workspace.js:415` |
| EX:21 · U06 | Windows and Linux window menus | not wanted | Plan §3 and goals:24 restrict this release to macOS. · `C/AppTitleBar/index.js:2` |
| EX:22 · U15 | Embedded App live preview | not wanted | Plan Q17 and goals:120. Existing App code remains editable, D357. · `C/AppView/index.js:16` |
| EX:23 · U09 | Destructive file confirmation | other | shell/menu → notice/view → shell/trash sends items to Trash after confirmation. D430. shell/leaving_tests:180 · `C/TypeToConfirmDeleteModal/index.js:38` |
| EX:24 · U13 | AI redaction controls | part | settings/assistant_view has a hidden-name list and reviewed prompts. No separate controls for headers, body, variables and response. D387. · `C/Preferences/AI/index.js:52` |
