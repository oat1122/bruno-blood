# 04 โครงแอปและหน้าจอรอบนอก (shell)

ต้นแบบ `bruno` commit `820a6da8d` · Blood 0.0.26 · `A/`=`packages/bruno-app/src` · `C/`=`A/components` · `E/`=`packages/bruno-electron/src`

## 1. สรุป

1. ขอบเขตนี้ใหญ่ราว 40-50k บรรทัด React · หน้าจอ/dialog/เมนูทั้งหมดอยู่ในข้อ 2A
2. แบ่งงานขนานได้จริงเพราะมี `v.scope(key, Child -> Msg, body)` กับ `ui.Effect.map` (`pkg.sig`, ยังไม่ได้ลองเขียน) ต้องทำโครง root + enum กลางให้เสร็จและ freeze ก่อน
3. `ui.kit` รับธีมแค่ `ui.tokens.Theme` (Dark/Light) จึงใช้กับ 22 ธีมของ Bruno ไม่ได้ ต้องเขียนชิ้น UI เองใน `shared/`
4. ยังไม่พบ API: ลากไฟล์จาก OS เข้าแอป, อ่านธีมของระบบ, ติดเมนูบาร์ native (มีชนิด `ui.Menu` แต่ไม่เจอฟังก์ชันติดตั้ง) ต้อง spike ก่อนเริ่ม
5. ของใช้ซ้ำมากสุด: icon, toast, ปุ่ม, modal, เมนู dropdown, tooltip, ช่องข้อความ, ตารางแก้ไขได้
6. ส่วนที่ goals.md ไม่พูดถึง (★) มีมาก เช่น workspace, หลาย environment format, snapshot, cookies manager, devtools, notifications

## 2. รายการฟีเจอร์

### 2A. หน้าจอ dialog เมนู ครบทั้งหมดในขอบเขต

**โครงหน้าต่าง** (`A/pages/Bruno/index.js:104`): แถบแจ้ง Rosetta · AppTitleBar · Sidebar | (RequestTabs + เนื้อแท็บ หรือ ManageWorkspace) | แผง AI | แผง Variables · Devtools · StatusBar · dialog บันทึก request ชั่วคราว · OpenCollectionModal

**เนื้อแท็บ** (`C/RequestTabPanel/index.js`): request (http/graphql/grpc/ws/app), response-example, mock-response, collection-settings, collection-overview, folder-settings, collection-runner, environment-settings, global-environment-settings, preferences, workspaceOverview, workspaceEnvironments, openapi-sync, openapi-spec, api-spec, mock-server, changelog · สถานะ: StartPage, Loading, Collection/Request/Folder/Example not found, request partial (not loaded)

**หน้าเต็ม/แผง**: StartPage, WelcomeModal 4 ขั้น, ManageWorkspace, WorkspaceOverview (สถิติ, quick actions, ป้าย convert, รายการ collection, docs), Devtools แท็บ Console/Network/Performance/Terminal (+รายละเอียด request/error), Preferences 10 แท็บ (general, themes, display, proxy, clientCert, keybindings, ai, cache, support, beta)
- CollectionSettings: overview, headers, vars, auth, script, tests, settings (ใน settings: presets, proxy, client cert, protobuf, http, graphql) (`C/CollectionSettings/index.js`)
- FolderSettings: headers, script, test, vars, auth, docs, settings(tags) · แท็บเริ่มต้น headers (`C/FolderSettings/index.js`)

**Dialog** (ฐาน `A/ui/Modal`):
- Sidebar: NewRequest, NewFolder, NewApp, CreateCollection, Clone/Rename/Delete item, DeleteCollectionItems, Info, IgnoreCollectionItem, RunCollectionItem, GenerateCode, CreateExample, Rename/DeleteResponseExample, Clone/Rename/Delete/Remove(หลายตัว)/MoveToWorkspace collection + ยืนยันทิ้ง draft, ChangeCollectionVersion, ShareCollection, ExportToPostman, GenerateDocumentation, ImportCollectionLocation, BulkImportCollectionLocation, CloneGitRepository, SelectCollection, PostmanPackageReport, GoldenEdition★
- API spec: Create, Rename, Clone, Delete, Remove, ConfirmAction, GenerateCollectionFromSpec
- Environment: Create, Copy, Rename, Delete (หลายตัว), Import (Upload → Review), Export, DeleteDotEnv, ConfirmSwitchEnv, ConfirmCloseEnvironment (ทั้ง collection และ global)
- Workspace: Create, Import, Rename, Remove, Delete, ConnectGitRemote, RemoveGitRemote
- แท็บ/ปิดแอป: ConfirmRequest/Folder/Collection/ApiSpec Close (Cancel · ปิดไม่บันทึก · บันทึกแล้วปิด), SaveRequestsModal (หลาย draft/quit), SaveTransientRequest (1 ตัว / container หลายตัว)
- อื่น: Cookies + ModifyCookie + ลบ cookie + ล้างทั้ง domain, NotificationsModal★, GlobalSearch, OpenCollectionModal (หน้า Recents, My Computer, Choose Folder, Import, Git URL, Search Locations), MigrateToYml, BulkMigrateToYml (เลือก → progress → retry), MigrationDraftsStep, GitNotFound, IpcError, SaveFileError, TypeToConfirmDelete, BrunoSupport★
- Dialog ของ agent อื่นแต่ใช้ฐานเดียวกัน: PromptVariables, Grpcurl, MockServer, OpenAPISync

**เมนู** (`⋯` / คลิกขวา / dropdown):
- Collection (`C/Sidebar/Collections/Collection/CollectionRow/index.jsx:430-580`): New Request, New Folder, New App, Run, Clone, OpenAPI, Paste (มี clipboard), Rename, Share, Generate Docs, Collapse, Reveal, Create Mock server, Settings, Open in Terminal, Move into Workspace (path อยู่นอก workspace), Remove
- Item (`.../CollectionItem/CollectionItemRow/index.jsx:485`): folder = New Request/Folder/App, Run · Clone, Copy, Paste, Rename, Run, Generate Code (http/graphql, ไม่มี URL → toast), Create Example (http), Reveal, Ignore, Info, Settings, Open in Terminal, Delete
- Example (`.../ExampleItem/index.js:171`): Rename, Clone, Generate Code, Delete · Bulk: Remove Selected, Collapse/Expand, Delete
- แท็บ (`C/RequestTabs/RequestTab/index.js:831`): New Request, Clone, Revert Changes, Close, Close Others/Left/Right/Saved/All
- หัว Collections: Search, New collection (พิมพ์ในแถว), Open/Import, More [sort, Close all, Terminal, Save all] · หัว API Specs: Create, Open · เมนูแถว API spec 7 รายการ
- Title bar: Home, Workspaces [pin, Create, Open, Import, Manage], toggle sidebar/devtools/layout · AppMenu File/Edit/View/Help (Win/Linux) `C/AppTitleBar`
- macOS menu bar (`E/app/menu-template.js`): Collection, Edit, View, Window, Help
- CollectionHeader (`C/RequestTabs/CollectionHeader/index.js`): สลับ workspace/collection, view mode request/app/file, Variables, AI, ปุ่ม Runner, ป้าย migrate, overflow [File/Code mode, OpenAPI, Mock Server, Settings], workspace [Overview, Rename, Reveal, Terminal, Export]
- StatusBar (`C/StatusBar`): Preferences, Theme (Light/Dark/System + รายการธีม), Notifications, GitHub, Search, Cookies, Dev Tools (badge error), version
- Environment row: Export, Rename, Duplicate, Select all, Delete(n) · ManageWorkspace row: Open in Terminal, Rename, Remove, Delete · Environment selector (แท็บ Collection/Global) · `+` แท็บ: HTTP/GraphQL/gRPC/WS · JS Sandbox popover (Safe/Developer)

### 2B. ตารางฟีเจอร์

ก่อน: K=ชนิดข้อมูลกลาง+ตัวอ่านไฟล์ (นอกขอบเขต) · Sh=โครง shell · P=ชิ้น UI พื้นฐาน · ED=ช่องแก้โค้ด (agent อื่น) · ★=goals.md ไม่ได้พูดถึงตรงๆ

| ฟีเจอร์ | ต้องเหมือนเดิม | ต้นแบบ | ขนาด | ก่อน | Blood ใช้/ขาด |
|---|---|---|---|---|---|
| โครงหน้าต่าง+routing แท็บ | ผังตาม 2A | `A/pages/Bruno/index.js` | L | K | `ui.app`, `v.scope` |
| Title bar ★ | workspace dropdown, pin, ปุ่ม toggle | `C/AppTitleBar` | M | Sh,P | `Toolbar.Unified` ยังไม่ได้ลอง; ปุ่มหน้าต่าง Win/Linux ไม่เกี่ยวถ้าทำแค่ macOS |
| เมนูบาร์ native ★ | รายการตาม menu-template | `E/app/menu-template.js` | M | Sh | `ui.Menu` มี แต่ไม่เจอวิธีติดตั้ง |
| Status bar ★ | ตาม 2A | `C/StatusBar/index.js` | S | Sh,P | พอ |
| Sidebar กว้าง/พับ | 220-600, ลากต่ำกว่า 150 = พับ | `C/Sidebar/index.js:23-26` | M | Sh | `View.on_drag`, cursor `ResizeEW` |
| ต้นไม้ collection | ลำดับ, lazy mount, virtualize | `A/utils/collections/flattenSidebarTree.js` | XL | K,P | `v.list` (ยังไม่ได้ลองกับหมื่นแถว) |
| ค้นใน sidebar | ซ่อน app, เปิดเผยผลแม้พับอยู่ | `flattenSidebarTree.js` | S | ต้นไม้ | `fuzzy` ไม่จำเป็น เป็น substring |
| เลือกหลายแถว + bulk ★ | คลิกนอกแถว = ล้าง | `C/Sidebar/Collections` | M | ต้นไม้ | อ่าน modifier ตอนคลิก ยังไม่ได้ตรวจ |
| ลากวางย้าย/เรียง | above/inside/below, ข้าม collection | `A/utils/collections/index.js:1661,1693` | L | ต้นไม้, K | `on_drag` ให้แค่พิกัด ต้องคำนวณแถวเป้าหมาย+เงาลากเอง |
| เมนูคลิกขวา/`⋯` | รายการ+เงื่อนไขตาม 2A | ดู 2A | L | P(menu) | `on_right_click`, `ui.kit.menu_with` (วางที่ตำแหน่งเมาส์ ยังไม่ได้ตรวจ) |
| Clipboard ของ item | copy/paste โฟลเดอร์และ request | `CollectionItemRow` | S | ต้นไม้ | state ในแอป + `.lua` ตามไฟล์ |
| แท็บ: preview/ถาวร/ปิด/เปิดซ้ำ | ข้อ 3 | `A/providers/ReduxStore/slices/tabs.js:70,439` | L | K | ตรรกะล้วน + property test |
| แถบแท็บ | ลากเรียง, เลื่อน 120px, middle-click, จุด draft, ตัวเอียง preview | `C/RequestTabs` | L | แท็บ,P | `Button.Middle` มีใน `InputKind`; hook จาก View ยังไม่ได้ตรวจ |
| ยืนยันปิด/บันทึกหลายตัว | 3 ปุ่ม, ลำดับตามแท็บ | `A/providers/App/ConfirmAppClose` | M | แท็บ,P | `ClosePolicy.Ask`, `Shell.on_quit` |
| Request ชั่วคราว ★ | ชื่อ Untitled N, บันทึกเลือกที่ | `C/SaveTransientRequest` | L | แท็บ,ต้นไม้ | พอ |
| แบ่งช่อง request/response ★ | ค่าตามข้อ 3 | `C/RequestTabPanel/index.js:55-62` | M | Sh | `on_drag`; refinement type ตาม goals |
| Workspace (สร้าง/เปิด/นำเข้า/จัดการ) ★ | `workspace.yml` | `E/utils/workspace-config.js:206`, `C/ManageWorkspace`, `C/WorkspaceSidebar` | L | K | `yaml`, `ui.desktop.open_files/save_file` |
| Workspace overview+docs ★ | ตาม 2A | `C/WorkspaceHome` | M | Workspace, markdown | `md` ไม่วาดในหน้าต่าง ต้องเขียน |
| Git remote ของ workspace ★ | ghost row สำหรับ collection ที่ยังไม่ clone | `A/utils/collections/index.js:2175` | M | Workspace | เรียก `git` ของเครื่อง |
| Clone จาก Git | progress, SSH fallback, เลือก branch | `C/Sidebar/CloneGitRespository` | M | P | subprocess |
| Git diff viewer | เทียบ url/params/headers/body/auth | `C/Git/VisualDiffViewer` | M | ED | `diff` (ผู้ใช้หลักคือ OpenAPI sync) |
| StartPage ★ | ปุ่มเริ่ม/สร้าง/ลิงก์ | `C/StartPage` | S | Sh,P | `open_url` |
| Welcome ★ | 4 ขั้น, แสดงเมื่อ `hasSeenWelcomeModal=false` | `C/WelcomeModal` | S | ธีม,P | พอ |
| OpenCollectionModal ★ | 6 หน้า, สแกนเครื่อง, recents, drop | `C/OpenCollectionModal`, slice `open-collection-modal` | XL | K,P | สแกนใน task พื้นหลัง; ไม่เจอ event ลากไฟล์เข้า |
| Environment collection/global | รายการ, เปิดใช้, สี, extends, ค้น | `C/Environments`, `C/WorkspaceHome/WorkspaceEnvironments` | XL | K, ตาราง | พอ (สองหน้าเกือบซ้ำกัน ทำชิ้นเดียว) |
| ตารางตัวแปร+secret+dataType | ข้อ 3 | `C/EnvironmentVariablesTable` | L | ตาราง, ED | `ui.TextField` บรรทัดเดียว + ลาก |
| ไฟล์ `.env` ★ | โหมดตาราง/ดิบ, ชื่อขึ้นต้น `.env` | `C/Environments/DotEnvFileEditor` | M | Env | `watch` |
| ที่เก็บ secret ★ | แยกจากไฟล์ collection | `E/store/env-secrets.js`, `global-environments.js` | M | K | `ui.desktop` credential (Keychain) |
| Collection settings | 7 แท็บ + จุด/ตัวเลขบอกมีค่า | `C/CollectionSettings` | XL | ED, ตาราง, editor auth/header (agent อื่น) | client cert ⛔, SSL ⛔ |
| Folder settings | 7 แท็บ, tags | `C/FolderSettings` | M | เหมือนบน | script เป็น Lua ตาม goals |
| Preferences general/display/cache/beta/support/themes ★ | ค่าเริ่มต้นข้อ 3 | `C/Preferences`, `E/store/preferences.js:16` | L | P | `set_ui_scale`; ฟอนต์ `Window.font` (เลือกจากฟอนต์เครื่อง ยังไม่ได้ตรวจ) |
| Preferences proxy / clientCert | ช่องเดิม | `C/Preferences/ProxySettings` | M | P | PAC, cert ⛔ (คำถาม Q3) |
| Preferences keybindings | บันทึกปุ่ม, ตรวจชน/สงวน | `C/Preferences/Keybindings/index.js` | L | ปุ่มลัด | ต้องรับ key ดิบ: `InputKind.Key` |
| Preferences AI | provider/key/security/autocomplete | `C/Preferences/AI` | L | P | agent AI เป็นเจ้าของ (ยังไม่ได้ตรวจเนื้อใน) |
| ปุ่มลัดทั้งหมด | ข้อ 3 | `A/providers/Hotkeys` | M | Sh | `View.key`, `Cmds.focus`; scope ตามจุด focus ยังไม่ได้ตรวจ |
| ธีม 22 ตัว | token ครบ + Light/Dark/System | `A/themes/index.js:20-160`, `A/providers/Theme` | L | - | `ui.Color`, `ui.Style`; ตามระบบ: ไม่เจอ API |
| i18n ★ | มีแค่ en 21 บรรทัด ใช้หน้า Support หน้าเดียว | `A/i18n` | S | - | ใช้ข้อความอังกฤษตรง ไม่ต้องทำระบบ |
| จำหน้าจอเดิม (snapshot) ★ | ข้อ 3 | `A/utils/snapshot/index.js`, `E/services/snapshot` | L | แท็บ,ต้นไม้,Env | `@derive` JSON; `Shell.every`/`Cmds.after` debounce |
| Autosave ★ | ปิดเป็นค่าเริ่มต้น, 1000ms ต่อ key | `A/providers/ReduxStore/middlewares/autosave` | S | K | `Cmds.after`; `verify` ชนกับไฟล์เปลี่ยน |
| ติดตามไฟล์เปลี่ยน | add/change/unlink, unlink หน่วง 100ms | `A/providers/App/useIpcEvents.js:99-118` | M | K | `watch` + `Shell.fd`/wakeup (การต่อกับ UI loop ยังไม่ได้ตรวจ) |
| Global search ★ | ข้อ 3 | `C/GlobalSearchModal` | S | K,Sh | SIMD search ตาม goals |
| Cookies manager ★ | ตาราง+ค้น domain, โหมด raw, หมดอายุต้องอนาคต | `C/Cookies`, `E/store/cookies.js` | M | cookie jar, P | `http` cookie; เข้ารหัสด้วย Keychain; raw parse เขียน/ใช้ของ http (ยังไม่ได้ตรวจ) |
| Notifications ★ | แท็บ All/Unread, อ่าน/ล้าง, กรองตาม version และวันติดตั้ง | `C/Notifications`, slice `notifications` | S | P | ดึง `appinfo.usebruno.com` (`E/ipc/notifications.js:6`) → Q4 |
| Devtools console/network ★ | log สูงสุด 1000, filter ระดับ/method, สูง 150-70% | `C/Devtools`, slice `logs` | L | Sh,ED | `v.list` |
| Devtools terminal | หลาย session, cwd ตามที่เลือก | `C/Devtools/Console/TerminalTab` | M | Sh | `ui.terminal` (ยังไม่ได้ตรวจ API) |
| Devtools performance ★ | CPU/memory ทุก 2000ms | `C/Devtools/Performance` | S | Sh | ต้องอ่านค่า process เอง ยังไม่ได้ตรวจ |
| JS Sandbox / Security ★ | safe (ค่าเริ่ม) / developer | `C/SecuritySettings/JsSandboxMode` | S | K | Lua → Q5 |
| Share/Export | ZIP, YAML, Postman; เตือน gRPC/WS | `C/ShareCollection` | S | ตัวแปลง | ZIP ใน std ยังไม่ได้ตรวจ |
| Migrate bru→yml ★ | เดี่ยว/หลายตัว, ถาม draft ก่อน, ยกเลิกแล้วคืนไฟล์, progress 3 ช่วง | `C/MigrateCollectionToYmlModal`, `C/BulkMigrateCollectionsToYmlModal` | M | K | ต้องย้าย `.lua` ด้วย (stem เดิม) |
| Toast | success/error/id ซ้ำแทนที่ | ใช้ 148 ไฟล์ | S | - | `ui.kit.toast` (ธีมจำกัด) |
| Telemetry★, Changelog★, GoldenEdition★, BrunoSupport★, Help★ | แสดงตามเดิม | `A/providers/App`, `C/ChangelogTab` | S | Q4 | เนื้อในยังไม่ได้ตรวจ |

อยู่ในกรอบหน้าจอแต่ยังไม่ได้ตรวจเนื้อใน (ให้ coordinator ยืนยันเจ้าของ): VariablesSidebar, AI chat/AIAssist, MockServer, OpenAPISyncTab, ApiSpecPanel, Documentation, CollectionApp/AppView (⛔)

## 3. รายละเอียดที่พลาดง่าย

**ต้นไม้** (`flattenSidebarTree.js`): โฟลเดอร์ (seq แล้วชื่อ) → app (seq) → request (seq) · ข้าม `isTransient` · example เฉพาะ http ที่ไม่พับ · แถว CTA ว่างเมื่อไม่มีลูก (collection ต้อง mounted และไม่ loading) · id แถว `col:uid`, `collectionUid:JSON(ancestors):uid`, `ghost:path`
- ลำดับ collection ตาม `workspace.yml`; sort วน default → A-Z → Z-A (`CollectionsSection/index.js:105-135`)
- คลิกชื่อ collection = lazy mount + เปิด + ตั้ง sandbox `safe` ถ้าไม่มี (เขียนค่า) + เปิดแท็บ settings · คลิกลูกศร = พับอย่างเดียว · คลิก item = preview, ดับเบิลคลิก = ถาวร
- ปล่อยลาก: โฟลเดอร์ บน 30% above / ล่าง 30% below (>70%) / กลาง inside; อื่นๆ ครึ่งบน/ล่าง · ห้ามลงลูกตัวเอง · หลังย้ายจัด `seq` 1..n ใหม่ทั้งต้นทางปลายทาง (`utils/collections/index.js:1570-1660`)

**แท็บ** (`slices/tabs.js`): หาซ้ำด้วย uid แล้ว (collection, pathname, type, example) · ชนิดเดี่ยวต่อ collection: runner, env settings, global env, preferences, overview, environments, openapi-sync/spec, changelog, mock-server, api-spec · ถ้าแท็บ **สุดท้าย** เป็น preview ของ collection เดียวกันให้แทนที่
- ปิดตัว active → แท็บเดียวกัน collection ตัวสุดท้าย, ไม่มีก็ overview · stack เปิดซ้ำ 50 (`:12`) ไม่รวม transient
- แก้ค่าในแท็บ preview = กลายเป็นถาวร (`middlewares/draft`) · แถบแสดงเฉพาะแท็บของ collection ที่ active · คลิกแท็บ active ซ้ำ = เผยใน sidebar
- เมนู "Close" บันทึก draft เงียบๆ ก่อนปิด แต่ปุ่ม x/⌘W ถามยืนยัน · ปิดแท็บ ws ต้องตัด connection
- แท็บเริ่ม: http `params`, grpc/ws `body`, graphql `query`

**แบ่งช่อง**: ซ้ายขั้นต่ำ 350, ขวา 490, บน/ล่าง 150, ลากใกล้ขอบ 80 = พับ, 100 = กาง, ดับเบิลคลิกเส้น = reset · แนวตั้ง + console เปิด บีบ request เหลือ 200 แล้วคืน

**Environment**: แถวว่างท้ายตารางเสมอ · ชื่อต้องตรง `^[\w-.]*$` (`utils/common/regex.js:5`) ห้ามว่าง · secret ชื่อซ้ำ = error · แท็บ variables/secrets บันทึกแยกกัน แถว secret ไปท้ายไฟล์ · ไม่มีอะไรเปลี่ยน = toast `No changes to save` · เรียงชื่อแล้วลากไม่ได้ · draft เก็บหลังหยุดพิมพ์ 300ms · ไฟล์เปลี่ยนจากข้างนอกขณะแก้: ใช้กฎ adopt/skip/noop (`reconcile.js`) · เปลี่ยน env ขณะมีแก้ค้าง = ConfirmSwitchEnv
- global env อยู่ `<workspace>/environments/<ชื่อ>.yml` (`E/store/workspace-environments.js:14-30`) · secret อยู่ store แยก จับคู่ด้วย path collection + ชื่อ env + ชื่อตัวแปร

**Preferences ค่าเริ่ม** (`E/store/preferences.js:16`): sslVerification true, httpVersion HTTP/1, timeout 0, store/send cookies true, ฟอนต์ 13 (1-32), zoom 100 (50-150), autoSave ปิด/1000 (ขั้นต่ำ 100), layout horizontal, proxy `inherit`, searchFolders ≤200, mockServer isolated · บันทึกแบบ optimistic แล้ว rollback ถ้าพลาด

**ปุ่มลัด** (`keyMappings.js`) เก็บเป็นสตริงคั่น `+bind+` แยก `mac`/`windows`; ผู้ใช้ override ใน `preferences.keyBindings`; ปิดทั้งหมดได้; ค่า default ยอมหลีกให้ปุ่มที่ผู้ใช้ตั้งชน · mac (windows ใช้ ctrl แทน cmd):
- แท็บ: close ⌘W, closeAll ⌘⇧W, save ⌘S, saveAll ⌘⇧S, saveWorkspace ⌥⇧S, reopen ⌘⇧T, ตำแหน่ง ⌘1-8, ท้ายสุด ⌘9, ก่อน/ถัด ⇧⌘[ ], ย้าย ⌘[ ]
- sidebar: ค้น ⌘F, copy ⌘C, paste ⌘V, clone ⌘D, rename ⌘R, พับ ⌘\ · request: ส่ง ⌘↩, layout ⌘J, prettify ⌥⇧F, autocomplete ⌥Space (win ctrl+Space)
- import ⌘O, open ⌘⇧O, env ⌘E, new ⌘N, search ⌘K, zoom ⌘= ⌘- ⌘0, terminal ⌘T, prefs ⌘, , quit ⌘Q (win ctrl+⇧Q)
- ในช่องโค้ด (agent อื่น): ⌘↩, ⌘Y/⌘I fold, ⌘/, ⌘F, ⌘⌥F · ปุ่ม sidebar ต้องไม่ชนการพิมพ์ในช่องข้อความ

**Global search**: ว่าง = Documentation + collection เรียงชื่อ · debounce 300ms · ตัวเดียวที่ไม่ใช่อักษร/เลข = ไม่มีผล · แยกคำด้วยช่องว่างและ `/` ต้องตรงทุกคำ · ค้น path เฉพาะเมื่อมี `/` · เรียง docs, collection, folder, request, url, path แล้วชื่อ · ↑↓ วนรอบ, PageUp/Down ทีละ 5, Home/End · เฉพาะ workspace ปัจจุบัน

**Snapshot**: เวอร์ชัน `0.0.1` (`E/services/snapshot/index.js:6`) โครง {activeWorkspacePath, extras{devTools, sidebar}, workspaces[], collections[{env, isOpen, isMounted, activeTab, tabs[]}]} · แท็บอ้างด้วย pathname ไม่ใช่ uid (accessor `pathname`, `pathname::exampleName`, `type`) · ไม่เก็บ changelog, variables, migration · debounce 1000ms เขียนเมื่อ ready เท่านั้น (`utils/snapshot/index.js:50`) · collection ที่ยังไม่ mount และ workspace อื่นต้องไม่ถูกเขียนทับ · ขนาดหน้าต่าง+themeMode อยู่ `E/store/window-state.js` (1280x768)
- ของเดิมยังเก็บกระจายใน localStorage: `bruno.theme`(system), `themeVariantLight/Dark`, ความกว้าง sidebar, notification read/cleared → รวมเป็นไฟล์เดียวได้ · scroll ล้างทุกครั้งที่เปิดแอป (`providers/App/index.js:17-18`)

**ธีม**: 9 สว่าง + 13 มืด · token กลุ่มหลักใน `themes/light/light.js` ตรวจด้วย schema `themes/schema/oss.js` (1213 บรรทัด ใช้เป็นรายการ field ได้) · สีเป็น hsl()/rgba ต้องแปลงและ blend ใน sRGB (`Color.mix_srgb`)

### สิ่งที่ผูกกับ DOM/webview ต้องออกแบบใหม่

| ของเดิม | ออกแบบใหม่ |
|---|---|
| CodeMirror ในทุกช่อง (ตารางก็ใช้ เพื่อไฮไลต์ `{{var}}`, tooltip, เติมคำ) | ช่อง `VarField` บน `TextField`/`editor` (ต้องตกลง API กับ agent ED ก่อน) |
| react-dnd / mouse drag | state ลากของหน้าจอ + คำนวณเป้าจากพิกัด, วาดเส้น/เงาเอง |
| virtuoso, ResizeObserver, ปุ่มเลื่อนแท็บ | `v.list`, `WindowInfo`/`Resize`, `v.measure_text` |
| tippy/Portal/z-index, focus trap, ปิดด้วย Esc/คลิกนอก | ชั้น overlay กลางชั้นเดียว + `Style.overlay` |
| Modal รับ Enter=ยืนยัน, Esc=ปิด, fade 500ms | ฐาน dialog ของเราต้องทำเหมือน (`A/ui/Modal`) |
| `document.execCommand` (เมนู Edit), `window.dispatchEvent` บันทึก .env, `matchMedia`, localStorage | Msg ตรงๆ / ไฟล์ค่าแอป / ถาม spike เรื่องธีมระบบ |
| TipTap RichTextEditor, swagger-ui, GraphiQL DocExplorer | ตัววาด markdown เอง, ดู spec เป็นข้อความ/รายการ endpoint, explorer เอง (ต้องบอก user ว่าไม่เหมือนเดิม) |
| AppView/AppWebviewPane (New App, view mode app) | ⛔ เก็บไฟล์ไว้ครบ แสดงข้อความว่าไม่รองรับ |
| xterm.js, tabler icon 219 ชื่อ | `ui.terminal`; `v.icon(symbol_or_path, ...)` ต้องทำตารางจับคู่ (รูปแบบ path ยังไม่ได้ตรวจ) |

## 4. วิธีตรวจว่าเหมือนต้นแบบ

อ่านอย่างเดียว ยังไม่ได้รันอะไร
- ข้อมูลตัวอย่าง: `packages/bruno-tests/collection` (261 ไฟล์), `yml-collection` (10), `workspaces` (6) · `e2e/tests/**` มี fixture `workspace.yml` 17, `preferences.json` 222, snapshot json 3 ใช้ทดสอบโหลดค่า
- พอร์ต unit spec เป็น `*_tests.blood` (ตรรกะล้วน): `flattenSidebarTree.spec.js`, `utils/snapshot/index.spec.js`, `serializeSnapshot.spec.js`, `slices/tabs*.spec`, `EnvironmentVariablesTable/reconcile.spec.js`, `Hotkeys/keyMappings.spec.js`, `VariablesSidebar/utils.spec.js` · ใน `providers/ReduxStore` มี spec 47 ไฟล์
- e2e ใช้เป็นรายการ scenario (แปลงเป็นเทสต์ `ui.Scene` + `ui.FakeShell` + `ui.OutlineText`): environments 65, collection 74, sidebar 40, workspace 22, folder 21, open-collection-modal 16, naming-collisions 14, snapshots 13, preferences 9, shortcuts 9, cookies 7, transient-requests 6, devtools 4, variables-sidebar 3, onboarding 2, อื่นๆ (tabs, start, editable-table, dotenv, export, changelog) อย่างละ 1 · `e2e/pages/` บอกชื่อ control
- หน้าตา: ต้องมีภาพอ้างอิงจากแอปจริงต่อหน้าจอ (ธีม light/dark) ซึ่ง agent เก็บเองไม่ได้เพราะห้ามเปิดแอป → Q6 · สีตรวจอัตโนมัติได้: เทียบค่า token กับ `themes/**/*.js`

## 5. ชิ้นงานที่เสนอ

### 5A. State กลาง vs state หน้าจอ

| กลาง (`Core`) หน้าจออ่านอย่างเดียว | ของหน้าจอ (อยู่ใน `State` ของโมดูล) |
|---|---|
| workspaces+active, collections (tree, draft, mount), environments (collection/global/.env/active), tabs (รายการ, active, closed, ค่า view ต่อแท็บ), preferences, ธีม, keybindings, cookies, logs/network, runtime vars, clipboard, คิวงาน (เปิด request หลังไฟล์โผล่) | dialog เปิดอยู่+ค่าฟอร์ม, คำค้น, แถวที่เลือก, rename ในแถว, ลาก, hover, ขนาดที่กำลังลาก, scroll, แท็บย่อยที่ของเดิมไปอยู่ใน slice collections (`settingsSelectedTab`, `selectedSidebarUids`) |

ของเดิมรวมใน `slices/collections` (index 4647 + actions 4431 บรรทัด, ~105 thunk) ห้ามย้ายโครงนี้มาตรงๆ

แบบที่เสนอ:
```
shell/  app.State { core, sidebar: sidebar.State, tabs: tabbar.State, env: envview.State, ... }
        app.Msg  { Sidebar(sidebar.Msg), Tabs(tabbar.Msg), Env(envview.Msg), ..., Do(Action) }
        draw: v.scope("sidebar", Msg.Sidebar) { mut sv => sidebar.draw(s.sidebar, s.core, sv) }
core/   Action { Tabs(tabs.Cmd), Tree(tree.Cmd), Env(env.Cmd), Prefs(prefs.Cmd), ... }
```
- หน้าจอ `on(mut state, msg, core อ่าน, mut out: Vec<Action>)` ไม่แก้ `core` เอง · `Cmd` ของแต่ละโดเมนอยู่ไฟล์ของโดเมน เพิ่มคำสั่งไม่ต้องแตะ root
- หน้าจอย่อยที่ต้องใช้ `Cmds` (after, focus, animate) ต้องแปลง Msg กลับขึ้น root: มี `ui.Effect.map` แต่วิธีใช้กับ `ui.Cmds` ยังไม่ได้ลอง (ให้ U01 ตอบ)
- ชิ้น U06 ประกาศ **ครั้งเดียว** ให้ครบ: variant ของ `app.Msg`, `Action`, `TabKind` (ตาม 2A), `DialogKind` ที่เปิดข้ามโมดูล, `ShortcutId` + ไฟล์ stub ให้ทุกเจ้าของ หลังจากนั้นมีคนแก้ `shell/` คนเดียว (coordinator)
- ไฟล์ชนกันง่ายอีกจุด: `package.blood`, `theme.Theme` struct, `prefs.Preferences` struct → freeze ใน U02/U06

### 5B. ชิ้น UI พื้นฐาน เรียงตามที่ต้องทำก่อน (จำนวนไฟล์ที่ import)

icon (344) → toast (148) → button (106) → modal (86) → dropdown menu (65) → tooltip (50) → icon button (45) → ช่องบรรทัดเดียว (45) → form field+validation (formik 38) → code editor (25, agent อื่น) → popover (21) → ตารางแก้ไขได้/ลากเรียง/ปรับคอลัมน์ (20+) → status badge/dot, toggle, checkbox, แท็บพับล้น, select

### 5C. รายการชิ้นงาน (โฟลเดอร์ไม่ทับกัน; coordinator ต้องเทียบกับรายงานอื่น)

ทุกชิ้น "เสร็จ" ต้องผ่าน `blood check` + `blood lint` + `blood test` ของโฟลเดอร์ตน บวกเกณฑ์ในตาราง

| ID | ทำอะไร | โฟลเดอร์ | รอ | ยาก / เหตุผล | เกณฑ์เสร็จ |
|---|---|---|---|---|---|
| U01 spike UI | ลอง scope + map Cmds, on_drag ข้ามแถว, เมนูที่เมาส์, overlay ซ้อน, list 10k, icon, เมนูบาร์, ลากไฟล์, ธีมระบบ, ปิดแอปมี draft, พิมพ์ไทย | `docs/spike/`, `.claude/knowledge/` | - | ยาก: API ใหม่ไม่มีใครลอง | ทุกข้อมีคำตอบ ได้/ไม่ได้ + โค้ดตัวอย่างที่ check ผ่าน |
| U02 ธีม | struct token + 22 ธีม + Light/Dark/System | `theme/` | - | กลาง: เยอะแต่ตรงไปตรงมา | เทสต์เทียบค่า token สุ่มอย่างน้อย 5 ค่าต่อธีมกับต้นแบบ |
| U03 primitives | icon, button, toggle, checkbox, field, tooltip, toast, badge | `shared/control/` | U01,U02 | กลาง | เทสต์ Scene: คลิก/คีย์บอร์ด/disabled ทุกชิ้น, เปลี่ยนธีมได้ |
| U04 overlay | modal, menu+submenu+คีย์บอร์ด, popover, select, แท็บพับล้น | `shared/overlay/` | U01,U02 | ยาก: focus, ซ้อนชั้น, ตำแหน่ง | เทสต์ Enter/Esc/คลิกนอก/ลูกศร |
| U05 ตาราง | แก้ในช่อง, แถวว่างท้าย, ลากเรียง, ปรับคอลัมน์, sort, secret | `shared/table/` | U03 | ยาก: ใช้ทั้ง env, header, params | property test ลำดับแถว; agent request/env ใช้ API เดียว |
| U06 โครง shell | root, routing แท็บ, enum กลาง, stub, ชั้น dialog/toast, title bar, status bar, เมนูบาร์ | `shell/`, `main.blood` | U01, ชนิดข้อมูลกลาง | ยาก: ทุกคนต่อกับชิ้นนี้ | เปิดหน้าต่างได้ ทุก TabKind มี stub; เทสต์ routing |
| U07 แท็บ | ตรรกะ + แถบแท็บ + ยืนยันปิด | `tabs/` | U06,U04 | ยาก: กฎ preview/ปิด/เปิดซ้ำเยอะ | พอร์ต spec tabs ครบ; `verify` สถานะปิดกับ draft |
| U08 ต้นไม้ | flatten, list, ค้น, เลือกหลาย, ลากวาง, เมนู | `sidebar/tree/` | U06,U04, K | ยาก: virtualize+ลาก | พอร์ต flatten spec + `determineCollectionItemDrop`; 10k แถวเลื่อนได้ |
| U09 dialog sidebar | CRUD, New*, Info, Ignore, ApiSpec, ย้าย/ลบ (+`.lua` ตามไฟล์) | `sidebar/dialog/` | U04,U08, K | กลาง | เทสต์ MemFs: rename/clone/delete พา `.lua` ไปด้วย |
| U10 workspace | workspace.yml, create/manage, overview, start, welcome, open-collection modal | `workspace/`, `onboarding/`, `opener/` | U06,U04, K | กลาง-ยาก: modal XL | อ่านเขียน `workspace.yml` 17 fixture ได้เหมือนเดิม |
| U11 env | หน้า env สองระดับ, ตัวแปร/secret, .env, import/export, selector | `environment/view/` | U05, ED, K | ยาก: reconcile+draft+secret | พอร์ต reconcile spec; secret ไม่ลงไฟล์ collection |
| U12 settings | collection+folder settings | `collection/settings/`, `folder/settings/` | U05, ED, editor auth/header ของ agent request | กลาง: ประกอบของคนอื่น | ครบ 7+7 แท็บ บันทึกแล้วไฟล์ส่วนอื่นไม่เปลี่ยน |
| U13 prefs+keys | ไฟล์ preferences, 10 แท็บ (AI เป็น stub), ปุ่มลัดทั้งตัวจัดการและตัวแก้ | `preferences/`, `shortcut/` | U04,U06 | กลาง | ค่าเริ่มตรงข้อ 3; เทสต์ชน/สงวน/บันทึกปุ่ม |
| U14 session | snapshot, autosave, คิวงานหลังไฟล์โผล่ | `session/` | U07,U08,U11 | กลาง: กฎ merge | พอร์ต serializeSnapshot spec; ปิดเปิดแล้วแท็บกลับมา |
| U15 ของย่อย | search, cookies view, notifications, share, migrate, security | `search/`, `cookie/view/`, `notification/`, `share/`, `migration/` | U04,U06, ตัวแปลง/cookie jar | ง่าย-กลาง: แยกกันอิสระ (แบ่งหลายคนได้) | เทสต์ค้นตามกฎ; ยกเลิก migrate คืนไฟล์ครบ |
| U16 devtools | console, network, terminal, performance | `devtools/` | U06, ED | กลาง-ยาก: terminal ยังไม่รู้ API | log ตัดที่ 1000; filter; เปิด shell ได้ |

ลำดับขนาน: U01+U02 → U03+U04 (+ U06 เริ่มคู่) → U05, U07, U08, U10, U13, U16 → U09, U11, U12, U15 → U14
ลำดับใน goals.md วาง settings/theme/ปุ่มลัดไว้ขั้น 7 แต่โครง token ธีมและ `ShortcutId` ต้องมีตั้งแต่ขั้น 3 ไม่งั้นต้องรื้อ
จุดเชื่อมที่ต้องตกลงก่อน code: `VarField`/code editor (agent ED), editor ของ auth/headers/vars (ใช้ทั้ง request และ settings), ชนิด `Core`

## 6. คำถามถึง user

1. **ใช้ข้อมูลร่วมกับ Bruno จริงไหม** (preferences, tabs ที่เปิดค้าง, secrets, cookies, รายชื่อ workspace): ก) แยกโฟลเดอร์ข้อมูลของแอปเราเอง ใช้ร่วมแค่ไฟล์ collection/workspace (แนะนำ) ข) นำเข้าครั้งเดียวจาก Bruno (secrets เข้ารหัสแบบ Electron อาจอ่านไม่ได้ ยังไม่ได้ตรวจ) ค) ใช้ไฟล์เดียวกัน (เสี่ยงเขียนทับ)
2. **ความหมายของ "เหมือนเดิม"**: ก) ผังและพฤติกรรมเหมือน ระยะ/ฟอนต์/animation ใกล้เคียงได้ (แนะนำ) ข) ต้องตรงระดับ pixel
3. **ช่องตั้งค่าที่ ⛔** (client cert, ปิดตรวจ SSL, custom CA ถ้า `tls` ไม่รับ (ยังไม่ได้ตรวจ), PAC, New App): ก) แสดงแบบ disabled พร้อมเหตุผล (แนะนำ) ข) ซ่อน
4. **บริการของ Bruno** (notifications จาก appinfo.usebruno.com, telemetry, Golden Edition, Support, ลิงก์ GitHub/Discord, changelog): ก) ไม่เรียกเซิร์ฟเวอร์ ไม่ส่ง telemetry, UI แจ้งเตือนว่างไว้, ลิงก์คงไว้ (แนะนำ) ข) เหมือนเดิมทั้งหมด ค) ตัดออก
5. **JS Sandbox Safe/Developer กับ Lua**: ก) คงสองโหมด Developer = เปิด `io`/`os` ให้ Lua ค่าเริ่ม Safe ข) มีแต่ Safe แล้วซ่อนตัวเลือก (แนะนำจนกว่าจะมีคนต้องใช้) 
6. **ภาพอ้างอิงหน้าตา**: ก) user ถ่าย screenshot Bruno จริงตามรายการที่เราให้ (แนะนำ) ข) อนุญาตให้ agent เปิดแอปต้นแบบเก็บภาพ (เครื่องอาจค้าง) ค) ดูจากโค้ดอย่างเดียว

### ที่ยังไม่ได้ตรวจ

- ยังไม่ได้รันหรือ check โค้ด Blood ใดๆ · ความสามารถทั้งหมดดูจาก `blood guide ui` และ `share/skill/pkg.sig` เท่านั้น ข้อที่เขียนว่า "ไม่เจอ" คือค้นชื่อไม่พบ ไม่ใช่ยืนยันว่าไม่มี
- ยังไม่ได้อ่านเนื้อใน: ฟอร์มย่อยของ Collection/Folder settings, หลายแท็บของ Preferences, OpenCollectionModal, ApiSpecs, CloneGit, GenerateDocumentation, ImportEnvironment/Export, Console/Network ละเอียด, Changelog, telemetry, ชนิด dataType, เมนูใน WorkspaceOverview CollectionsList, snapshot service หลังบรรทัด ~200, theme token หลังบรรทัด 500
- จำนวนบรรทัด/ไฟล์เป็นการนับคร่าวๆ
