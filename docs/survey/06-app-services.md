# 06 งานเบื้องหลังของแอป (ต้นแบบ bruno commit 820a6da8d)

ย่อ path: `E/` = `packages/bruno-electron/src/`, `A/` = `packages/bruno-app/src/`, `S/` = `packages/bruno-sqlite/`
`[G-]` = `docs/goals.md` ไม่ได้พูดถึง

## 1) สรุป
- งานหลัก: ค่าตั้ง, ค่าลับ, workspace, environment, จัดการไฟล์, เฝ้าไฟล์, session, ค้นหา, ประวัติ request, terminal, git, AI
- จุดเสี่ยงงานหายในต้นแบบ: ไฟล์ถูกแก้จากข้างนอกขณะมี draft = Save ทับเงียบ; ไฟล์ถูกลบ/เปลี่ยนชื่อข้างนอก = draft หาย; ลบในแอป = ลบถาวร; เขียนไฟล์ไม่ atomic
- ค่าลับอยู่นอก collection และผูกกับ path: ย้าย collection แล้วค่าลับหาย; ค่าลับเดิมบน macOS อ่านต่อยาก (Blood `std.crypto` ไม่พบ AES-CBC)
- ต้นแบบ open-source ไม่มีหน้า Git status/diff/commit/push/pull (มีแค่ clone และผูก remote) แต่ตาราง goals ต้องการ
- ไฟล์ `.lua` ต้องถูกพาไปในทุกเส้นทางย้าย/คัดลอก/ลบ ต้นแบบคัดเฉพาะ `.bru`/`.yml` หลายจุด
- Blood: ไม่พบ API ใน signature สำหรับ single-instance, เมนูบาร์ native, URL scheme, ถังขยะ (ยังไม่ได้ลองเขียน)

## 2A) คำสั่ง IPC ทั้งหมดในขอบเขต (ชื่อเต็มขึ้นต้น `renderer:` เว้นแต่ระบุ)
| โดเมน (ไฟล์) | คำสั่ง → ทำอะไร |
|---|---|
| หน้าต่าง (`E/index.js`) | window-minimize/maximize/close (เฉพาะ win/linux), window-is-maximized/is-fullscreen, open-preferences, toggle-devtools, zoom-in/out, reset-zoom, set-zoom-level, toggle-fullscreen, open-docs, open-about; `menu:`reset-zoom/zoom-in/zoom-out; `main:cache-clear` (ล้าง snapshot) |
| Preferences (`E/ipc/preferences.js:20-105`) | ready (ส่งค่าตั้ง, global env, git version), save-preferences, clear-http-https-agent-cache, save-search-folders, save-search-whole-computer, refresh-pac-cache, theme-change, get-system-proxy-variables, refresh-system-proxy; `main:open-preferences` |
| Collection สร้าง/เปิด (`E/ipc/collection.js`) | create-collection:199, clone-collection:273, move-collection-to-workspace:346, rename-collection:477 (แก้ชื่อใน config), open-collection, `menu:open-collection`, open-multiple-collections:1370, set-collection-workspace:1396, remove-collection:1403 (ลืมอย่างเดียว), update-bruno-config:1938, ignore-folder:1946, mount-collection:2411, mount-workspace-scratch:2447, add-collection-watcher:2487, show-in-folder:2549 |
| Request/โฟลเดอร์ (ไฟล์เดียวกัน) | save-folder-root:514, save-collection-root:537, new-request:556, save-request:587, save-transient-request:605, save-multiple-requests:655, save-file:677, update-variable-in-file:732, rename-item-name:1118, rename-item-filename:1164, new-folder:1269, delete-item:1291, delete-transient-requests:1333, clone-folder:1640, resequence-items:1715, move-file-item:1775, move-item:1792, move-item-cross-format:1839, move-folder-item:1882, save-scratch-request:2509, load-request/load-request-via-worker/load-large-request:2262-2411, get-collection-json:2595 |
| Environment/.env (ไฟล์เดียวกัน) | create:759, save:805, rename:840, delete:882 `-environment`, save-dotenv-variables:899, save-dotenv-raw:919, create/delete-dotenv-file:937/961, save-environment-extends:985, update-environment-color:1013, export-environment:1035 (folder / single-file / single-object) |
| Import/export (ไฟล์เดียวกัน; ตัวแปลงเป็นขอบเขตคนอื่น) | import-collection:1442, convert-to-json, convert-postman-to-bruno, install-postman-packages (npm ใช้ไม่ได้เมื่อเป็น Lua), export-collection-zip:2606/yaml/postman, is-bruno-collection-zip, import-collection-zip:2712 |
| Cookie, security, OAuth2 (ไฟล์เดียวกัน) | delete-cookies-for-domain, delete-cookie, add-cookie, modify-cookie, get-parsed-cookie, create-cookie-string, save/get-collection-security-config, fetch:2085/refresh/cancel-oauth2…, is-oauth2-authorization-request-in-progress, load-gql-schema-file, open-devtools, update-ui-state-snapshot |
| ปิดแอป | `main:start-quit-flow`:2864, `main:complete-quit-flow`:2868, `main:force-quit`, `main:open-docs`, `main:collection-opened` |
| Mount/แปลงรูปแบบ | mount-collection-v2 (`E/ipc/mount.js:9`), migrate-collection-to-yml / cancel-… (`E/ipc/yml-migration.js:679-683`) |
| Workspace (`E/ipc/workspace.js`) | create:76, open:124, open-workspace-dialog, load-workspace-collections, load-unopenable-…, reorder-…, load-workspace-apispecs, get-last-opened-workspaces, rename:282, close:311, delete:326, export:353, is-bruno-workspace-zip, import:415, save-workspace-docs, load/create/delete/import/update/rename/copy-workspace-environment:505-566, add-collection-to-workspace:585, ensure-collections-folder, start-workspace-watcher, remove-collection-from-workspace:625, connect/disconnect-collection-(to/from)-git:661/680, get-collection-workspaces, get-default-workspace; `main:renderer-ready`:749 |
| Global env (`E/ipc/global-environments.js:53-271`) | create/save/rename/delete/select/get-global-environment(s), save-global-environment-extends, update-global-environment-color, save-workspace-dotenv-variables/raw, create/delete-workspace-dotenv-file |
| ไฟล์ระบบ (`E/ipc/filesystem.js`) | browse-directory/directories/files, browse-pac-file, exists-sync, resolve-path, is-directory, get-home-path, find-unique-folder-name |
| Session (`E/ipc/snapshot.js:5-29`) | snapshot:get, get-tabs, get-collection, get-sidebar, save; `internal:snapshot:reset` |
| ค้นหา | search-collections (stream `main:search-results`), search-window, search-cancel, `datastore:search-index:`search_index_size/clear (`search.js`); collection-search:find-in-folders/cancel/read-importable-file; collection-scan:start/cancel; recent-collections:remove-deleted-and-list; openapi-sync-source get-state/approve/dismiss (คนอื่น) |
| SQLite (`E/ipc/sqlite.js`) ขึ้นต้น `datastore:` | file-index:file_index_size/clear; runner_entries:delete_collection_runner_entries/list/get; request_logs:get_request_log/_summary; timeline_entries:list/get/delete_item…; network_entries:list/get/delete_all (หน้า 1-200) |
| Terminal (`E/ipc/terminal.js`) `terminal:` | create, input, resize, kill, list-sessions; ส่งกลับ `terminal:data:<id>`, `terminal:exit:<id>` |
| Git (`E/ipc/git.js`) | clone-git-repository, get-collection-git-remote-url, list-remote-branches-for-url, list-ssh-keys (มีเท่านี้) |
| AI (`E/ipc/ai/`) | get-ai-status, set/clear/get-ai-api-key, ai-test-provider, ai-generate-text, ai-generate-script, ai-stream-text, ai-stop-stream, ai-chat-stream/stop, ai-autocomplete/cancel, ai-copilot-sign-in/sign-in-with-github-cli/cancel-sign-in/refresh-models/sign-out |
| อื่น | register/unregister-app-document (Collection App ⛔), notifications-opened, start/stop/is-system-monitoring(-active) |

นอกขอบเขตผมและต้องมีคนรับ: `ipc/openapi-sync*.js`, `ipc/apiSpec.js`, `ipc/mock-server/`, `ipc/wsdl.js`, `ipc/network/`, `benchmark/`, `preload.js`

## 2B) รายการฟีเจอร์
| ฟีเจอร์ | พฤติกรรมที่ต้องเหมือนเดิม | ต้นแบบ | ขนาด | ต้องมีก่อน | Blood ใช้ / ขาด |
|---|---|---|---|---|---|
| หน้าต่าง, จำขนาด, zoom, เมนู | ดูข้อ 3 | `E/index.js:120-500`, `E/app/menu-template.js`, `E/store/window-state.js:3` | M | ui หลัก, settings | `ui.app`, `ui.Window.set_min_size`; เมนูบาร์ native ไม่พบ |
| ปิดแอปเมื่อมีงานค้าง | modal รวม draft ทุกชนิด เลือก save/ทิ้ง/ยกเลิก | `E/index.js:434`, `A/providers/App/ConfirmAppClose/SaveRequestsModal/index.js` | M | draft state | `ui.app.QuitPolicy.Ask`, `Shell.on_quit` |
| Single instance [G-] | เปิดซ้ำ = โฟกัสหน้าต่างเดิม | `E/index.js:167` | S | — | ไม่พบ API; ใช้ `std.sys.Fs.lock` + IPC เอง |
| ลิงก์ `bruno://` [G-] | ใช้อย่างเดียวคือ `/oauth2/callback` | `E/index.js:179-215`, `E/utils/deeplink.js` | S | — | ไม่พบ; goals ให้รับที่ localhost อยู่แล้ว จึงไม่ต้องทำ |
| Preferences | ค่าเริ่มต้น + deep merge + migration | `E/store/preferences.js:16` | M | appdata | `std.json` |
| Onboarding [G-] | ผู้ใช้ใหม่ได้ collection ตัวอย่าง | `E/app/onboarding.js` | S | workspace, ตัวเขียนไฟล์ | — |
| Workspace + default workspace | `workspace.yml`, เปิดตัว active ก่อน, ทิ้งรายการเสีย | `E/utils/workspace-config.js:251`, `E/ipc/workspace.js`, `E/store/default-workspace.js`, `E/utils/workspace-startup.js` | L | `yaml`, fileops | `yaml`, `zip` |
| สร้าง/เปิด/import/export collection zip | กัน symlink หนี, เติม `(n)`, ตัด `.git` | `E/ipc/collection.js:199,2606,2712`, `E/app/collections.js` | M | parser | `zip` |
| เปลี่ยนชื่อ/ย้าย/คัดลอก/ลบ/เรียงลำดับ | ดูข้อ 3 | `E/ipc/collection.js:1118-1938`, `E/utils/filesystem.js:410-640` | L | parser, path guard | `std.sys.Fs.rename/remove_tree/copy_file_with` |
| โหลด tree + cache | สถานะ loading/partial/error ต่อไฟล์, UID คงตาม path | `E/services/mount/`, `E/services/pool/`, `E/cache/requestUids.js` | L | parser, sqlite | `std.tasks`, `sql.sqlite`, `walk` |
| เฝ้าไฟล์ + รวมกับ draft | ดูข้อ 3 | `E/app/collection-watcher.js:906-965`, `A/providers/ReduxStore/slices/collections/index.js:66,3339,3428` | L | tree | `watch` (`watch.DarwinWatch`) |
| Environment + global env + ค่าลับ | ไฟล์ env + secrets แยก, `extends`, สี, export | `E/store/env-secrets.js:25`, `E/store/workspace-environments.js`, `E/store/global-environments.js` | M | secrets, parser | `ui.desktop.CredentialHost` |
| `.env`, shell env, system proxy [G- เฉพาะ shell env] | collection `.env` > workspace `.env` > env ของ OS | `E/store/process-env.js`, `E/app/dotenv-watcher.js`, `E/store/shell-env-state.js` | M | watch | `std.sys.Env`, `Process` |
| Cookie ลงดิสก์ | เข้ารหัสค่า, save debounce 5 s + ตอนปิด | `E/store/cookies.js` | M | secrets | `std.crypto.AesGcmKey` |
| Session / tabs / sidebar [G-] | กลับมาแท็บเดิม ความกว้าง devtools เรียงลำดับ | `E/services/snapshot/index.js` | M | appdata | `std.json` |
| Recent collections [G-] | สูงสุด 50, ลบที่หายจริง, ไม่ลบเมื่อไดรฟ์ถอด | `E/services/recent-collections/`, `E/app/recent-collections.js` | M | sqlite | `sql.sqlite` |
| Request ชั่วคราว (ยังไม่บันทึก) [G-] | อยู่ใน temp ต่อ PID ล้างของ process ตาย | `E/services/transient/index.js:29` | S | fileops | — |
| ค้นใน sidebar | ชื่อ/เนื้อไฟล์ `.bru .yml .yaml`, ยกเลิกได้, index ลง DB | `E/services/search/`, `E/services/search-index/` | L | tree, sqlite | เขียนแทน ripgrep ด้วย `walk` (+SIMD); `fuzzy` |
| หา collection ทั่วเครื่อง [G-] | ลึก ≤32, ขนาน 16, ข้าม network/cloud placeholder | `E/services/collection-scan/`, `E/services/collection-search/` | L | — | `walk`; อ่าน mount table ด้วย `Process` |
| ประวัติ request: timeline/network/runner | ล้างทุกครั้งที่เปิดแอป, body >1 MiB ลงไฟล์ | `E/services/request-logs/`, `E/services/sqlite/`, `S/migrations/0000007` | L | ส่ง request | `sql.sqlite` หรือ `bsqlite` |
| แปลง `.bru` → `.yml` ทั้ง collection [G-] | 3 เฟส rollback ได้ ยกเลิกได้ | `E/ipc/yml-migration.js` | M | parser, fileops | — |
| Terminal | shell `$SHELL`, 80x24, หลาย session | `E/ipc/terminal.js` | M | ui | `pty`, `vt`, `ui.terminal` |
| Git clone/remote | ปฏิเสธ URL ขึ้นต้น `-`, เลือก SSH key, ลบโฟลเดอร์ถ้าล้ม | `E/ipc/git.js`, `E/utils/git.js:719-808` | M | workspace | เรียก `git` ของเครื่อง |
| Git status/diff/log/commit/push/pull | ต้นแบบมีฟังก์ชันแต่ไม่มี IPC/หน้าจอเรียก | `E/utils/git.js:103-716` | L | คำถาม Q3 | `git`, `diff` |
| AI: provider, chat, สร้างสคริปต์, autocomplete | ดูข้อ 3 | `E/ipc/ai/` (JS ราว 4,800 บรรทัดรวม spec) | XL | secrets, settings, http | `http`, `http.tls`, `std.json` |
| AI: Copilot sign-in [G-] | device flow หรือ token จาก `gh` | `E/ipc/ai/copilot.js`, `E/utils/github-device-flow.js` | M | AI หลัก | `http`, `Process` |
| ข่าวแจ้งจาก `appinfo.usebruno.com` [G-] | ดึงหลังโหลดหน้า | `E/ipc/notifications.js` | S | http | คำถาม Q4 |
| System monitor [G-] | CPU/RAM/uptime ทุก 2 s | `E/app/system-monitor.js` | S | ui devtools | ไม่พบ API; อาจใช้ `ps` (ยังไม่ได้ตรวจ) |
| File picker, เปิด Finder/ลิงก์ | dialog เลือกไฟล์/โฟลเดอร์ | `E/ipc/filesystem.js` | S | ui | `ui.desktop.open_files/save_file/reveal_file/open_url` |

## 3) รายละเอียดที่พลาดง่าย

### 3.1 ข้อมูลนอก collection (userData; บน macOS น่าจะ `~/Library/Application Support/bruno` ยังไม่ได้ตรวจชื่อจริง ห้ามเปิดค่าจริง)
| ไฟล์ | เนื้อหา / รูปแบบ JSON | ค่าลับ |
|---|---|---|
| `preferences.json` | `preferences`, `window-bounds`, `maximized`, `themeMode`('system'), `themeBg`, `lastOpenedCollections[]`, `workspaces.lastOpenedWorkspaces[]` (ใหม่สุดอยู่หน้า) | proxy password และ client cert passphrase เป็น plaintext |
| `secrets.json` | `{collections:[{path(posix), environments:[{name, secrets:[{name,value}]}]}]}` ใช้ทั้ง collection และ workspace path | value เข้ารหัส |
| `global-environments.json` | env แบบเก่า + `activeGlobalEnvironmentUidByWorkspace{path:uid}` (ตัว active ยังอยู่ที่นี่); env ปัจจุบันเป็นไฟล์ `<workspace>/environments/<ชื่อ>.yml` | value เข้ารหัส |
| `cookies.json` | `{encryptedPasskey, cookies:{domain:[tough-cookie]}}` | passkey สุ่ม 32 byte เข้ารหัส, value เข้ารหัสด้วย passkey |
| `oauth2.json` | `{collections:[{collectionUid, sessionId, credentials:[{url,credentialsId,data}]}]}` | data เข้ารหัส |
| `ai-keys.json` / `ai-copilot.json` | `{keys:{providerId:…}}` / `{session:{account,apiEndpoint,models}, authSource}` | key และ token Copilot เข้ารหัสใน `ai-keys` (`copilot.js:365`) |
| `collection-security.json`, `openapi-sync-sources.json` | ผูกกับ path | ไม่ |
| `ui-state-snapshot.json` | version `0.0.1`; `activeWorkspacePath`, `extras{devTools,sidebar}`, `workspaces[]`, `collections[{pathname,environment,selectedEnvironment,isOpen,isMounted,activeTab,tabs[]}]`; เก็บแท็บ ไม่เก็บ draft | ไม่ |
| `bruno.db` (+ `sqlite-files/*.bin` mode 0600) | ตาราง `recent_collections`, `file_index_entries`, `search_index`, `files`, `request_logs`, `timeline/network/runner_entries`, `_migrations`; WAL; `history_entries` และ `gh_*` สร้างไว้แต่แอปนี้ไม่ได้ใช้ | header/body ของ request ไม่เข้ารหัส ล้างตอนเปิดแอป |
| `default-workspace[-N]/` | `workspace.yml` ชื่อ `My Workspace`, `collections/`, `environments/` | — |
| `global-environments-backup.json` | สำเนาตอน migrate (`E/store/default-workspace.js:105,334`) | **ค่าลับถอดรหัสแล้ว plaintext** |
| `tmp/transient/<pid>/bruno-*`, `bruno-scratch-*`, `tmp/yml-migration/backup-*` | request ที่ยังไม่บันทึก, backup | อาจมี |

การเข้ารหัส (`E/utils/encryption.js:32-176`): `$00:`+hex = Electron safeStorage; `$01:`+hex = AES-256-CBC, key=SHA-256(passkey หรือ `machineIdSync()`), IV 16 ศูนย์; ไม่มี prefix เก่า = EVP_BytesToKey(MD5); `''` คง `''`
อ่านต่อได้ไหม: ค่าที่ไม่ลับอ่านได้ (JSON ธรรมดา; `bruno.db` ยังไม่ได้ตรวจว่า `bsqlite` อ่าน WAL นี้ได้) ค่าลับ: `std.crypto` มี SHA-256, MD5, PBKDF2-SHA1, AES-GCM แต่ไม่พบ AES-CBC ต้องเขียนเอง; `$00:` ต้องอ่านกุญแจของ Electron ใน Keychain (`CredentialHost.get` มี; ชื่อ service และรูปแบบ Chromium v10 มาจากความรู้ทั่วไป ยังไม่ได้ตรวจ); รูปแบบ `machineIdSync()` ยังไม่ได้ตรวจ (package ไม่อยู่ใน node_modules)
store ส่วนใหญ่ `clearInvalidConfig:true` (`preferences.js:283`) = JSON เสียถูกล้างเงียบ แอปใหม่ควรเก็บไฟล์เสียไว้

### 3.2 ค่าเริ่มต้นและลำดับ
- request: sslVerification true, HTTP/1.1, keepDefaultCa true, store/sendCookies true, timeout 0; font `default` 13; proxy source `inherit`; layout `horizontal`; autoSave ปิด 1000 ms; zoom 100 (50-150 ทีละ 10); ssl session cache และ file cache ปิด; AI ปิด, redact 4 อย่างเปิด
- หน้าต่าง 1280x768, ขั้นต่ำ 700x400 (`E/index.js:264`), บันทึก bounds debounce 100 ms เมื่อไม่ maximize; mac ซ่อนแถบหัว
- เมนู: Collection(Open, Open Recent mac, Quit, Force Quit), Edit, View(devtools, Cmd+0/+/-, fullscreen), Window(Cmd+Shift+Q ปิด), Help(About, Documentation)
- เปิดแอป: shell env → ล้าง transient ของ PID ตาย → system proxy → เปิด DB (`E/index.js:577`) → เก็บกวาดไฟล์กำพร้า → ล้าง request logs → ส่ง preferences → default workspace → workspace เดิม (active ก่อน)
- ปิดแอป (`E/index.js:604-650`): หยุด scan/benchmark → ปิด watcher (รอ ≤2 s) → mount/search/logs → vacuum DB → save cookie → kill terminal; ระวัง `E/index.js:436` ฆ่า terminal **ก่อน** ผู้ใช้ยืนยันปิด
- UID collection/workspace = hash ของ path (default workspace = `default`); UID request คงด้วย cache ตาม path ต้องย้าย UID ตอน rename/move

### 3.3 `workspace.yml`
เขียนใหม่ทั้งไฟล์ เหลือเฉพาะ `opencollection, info{name,type}, collections[{name,path,remote}], specs[{name,path}], docs(|-)` **field อื่นและ comment หาย**; path relative แบบ posix เว้นแต่ `..` เกิน 2 ชั้น; lock ในโปรเซสเท่านั้น (10 s); `writeWorkspaceFileAtomic` ไม่ atomic จริง (`workspace-config.js:44-60`); บล็อก `.gitignore` `# Bruno managed collection remotes` … `# End …` (`:13-14`)

### 3.4 เปลี่ยนชื่อ ย้าย คัดลอก ลบ
| งาน | ขั้นตอน | กันงานหาย |
|---|---|---|
| ลบ request/โฟลเดอร์ (`:1291`) | ลบ UID → `unlinkSync` / `rmSync` recursive | ไม่มีถังขยะ; โฟลเดอร์ลบไฟล์ที่ไม่ใช่ Bruno ด้วย; มีแค่ตรวจว่าอยู่ใน collection |
| ลบ env, `.env`, collection จาก workspace พร้อมไฟล์ (`workspace.js:636`) | ลบถาวร | ไม่มี |
| ลบ workspace (`E/utils/delete-workspace.js`) | ถอด collection → ฆ่า terminal → `trashItem` | ที่เดียวที่ใช้ถังขยะ; ห้าม default, ต้องเปิดอยู่, ห้ามมี workspace ซ้อน |
| เปลี่ยนชื่อไฟล์ request (`:1164`) | parse → stringify → unlink เก่า → เขียนใหม่ | เติม ` 1` ถ้าชน, เปลี่ยนแค่ตัวพิมพ์ได้; เขียนล้ม = ไฟล์หาย |
| เปลี่ยนชื่อโฟลเดอร์ | แก้ `folder.bru` meta.name → rename | Windows: copy ผ่าน temp แล้วกู้ถ้าล้ม |
| move-item (`:1792`) | lock โฟลเดอร์ปลายทาง → ย้าย UID → copy → remove | ชื่อชนได้ชื่อใหม่, ห้ามย้ายเข้าตัวเอง; symlink โฟลเดอร์ถูกข้ามตอน copy แล้วถูกลบ; ไม่ rollback |
| move-file-item (`:1775`) | อ่าน → unlink → `safeWriteFileSync` | **ทับไฟล์ปลายทางได้** |
| move-folder-item / cross-format | ปฏิเสธถ้ามีอยู่ แล้ว rename / เขียนแบบ `wx` แล้วลบต้นทาง | ดี |
| clone-collection (`:273`) | โฟลเดอร์ใหม่ → config → copy **เฉพาะ `.bru`/`.yml`** | `.lua`, `.env`, proto, asset ไม่ตามไป |
| clone-folder (`:1640`) | สร้างจาก tree ในหน่วยความจำ | เฉพาะ http/graphql/grpc; ws และไฟล์อื่นหาย |
| ย้าย collection เข้า workspace (`:346`) | ปิด watcher → `fs.move` ไม่ทับ → แก้ workspace.yml (rollback ได้) | secrets/oauth2/security ที่ผูก path เดิมไม่ย้าย = ค่าลับหาย (ยืนยันแล้ว: ไม่มี method ย้าย path) |
| resequence (`:1715`) | เขียนไฟล์ request ใหม่จากข้อมูลในจอ | เสี่ยงเนื้อหาเปลี่ยนตอนแค่เรียง ต้องแก้เฉพาะ seq |

- เขียนไฟล์ทั่วไป `outputFileSync` ไม่ atomic; `withFileLock` ใช้กับ env ไม่ใช้กับ save request; ชื่อยาว ≤255
- `.lua` ต้องตาม: rename-filename, move-item, move-file-item, move-folder, cross-format, delete, clone-folder, clone-collection, save-transient, save-scratch, import/export; ชื่อชนต้องหาชื่อที่ว่างทั้งคู่; ขั้นตอนคู่ต้องไม่ทิ้งครึ่งทาง
- `.gitignore` ตอนสร้าง: `.env*`, `node_modules`, `.DS_Store`, `Thumbs.db`; export zip ตัด `node_modules/.git` แต่**รวม `.env`**; import collection zip ตรวจ symlink หนี แต่ import workspace ไม่ตรวจ
- collection config: ชื่อ ≤256, ignore มี `node_modules`,`.git` เสมอ; ตรวจ `opencollection.yml` ก่อน `bruno.json`
- yml-migration ตัด `.bru` ใน `bru.runRequest` **ภายในสคริปต์** ขัดกฎห้ามแก้ `script/tests` (Q6)

### 3.5 ไฟล์เปลี่ยนจากข้างนอกขณะแก้ค้าง
- watcher: awaitWriteFinish 80 ms, depth 20, ข้าม `node_modules .git .env* mocks/` + `ignore`; watch เต็มโควตาสลับเป็น polling (`collection-watcher.js:906-965`); ไฟล์ ≥2.5 MB โหลดแค่ metadata (`:35`)
- change: ค่าบนดิสก์แทนค่าฐาน, **draft อยู่ต่อ** เว้นแต่ draft เท่ากับดิสก์ (เทียบโดยไม่นับ seq/uid); ไม่มีคำเตือน แล้ว Save เขียนทับ (`save-request:587` ตรวจแค่ว่าไฟล์มีอยู่)
- unlink / เปลี่ยนชื่อข้างนอก: item ถูกลบพร้อม draft (`collections/index.js:3428`) ชื่อใหม่เป็น item ใหม่
- env file เปลี่ยน: แทน variables, `environmentsDraft` เก็บแยก; parse ล้ม: แสดง item พร้อม error และ raw
- goals ระบุใช้ `verify` กับ "บันทึกชนกับไฟล์ที่เปลี่ยนข้างนอก" จึงควรทำ state machine: clean / dirty / conflict / orphaned

### 3.6 เปิดสองแอป
ค่าเริ่มต้น process ที่สองปิดตัวและโฟกาสตัวแรก; `DISABLE_SINGLE_INSTANCE=true` ปลดได้และ**ไม่มี lock ข้าม process** (store JSON เขียนทั้งไฟล์, lock ไฟล์/workspace อยู่ในหน่วยความจำ, transient แยกตาม PID; SQLite ร่วมกันยังไม่ได้ตรวจ) แอป Blood กับ Bruno เดิมเปิด collection เดียวกันได้ จะเห็นการเขียนของกันผ่าน watcher และ Bruno เดิมไม่สนใจ `.lua`; แอปใหม่ห้ามเขียนลง userData ของ Bruno เดิม

### 3.7 AI
- provider: OpenAI, Anthropic, OpenAI-compatible (`chat-completions`|`responses`), Copilot; รายชื่อ model คงที่ใน `providers.js`
- ข้อมูลออกนอกเครื่องต้องผ่าน redaction (`context.js`): header/ชื่อที่ match token/secret/password ฯลฯ, response เหลือแค่โครง (array 3 ตัว, 30 key, ลึก 6)
- chat tool ≤8 รอบ, generate ≤6; autocomplete ≥3 ตัวอักษร, cache 100 รายการ/5 นาที; ยกเลิกด้วย id
- prompt และชนิดสคริปต์ผูกกับ JavaScript `bru.*` และ app HTML: ต้องเขียน prompt ใหม่เป็น Lua และ AI ต้องเขียนลง `.lua` ห้ามลง `script/tests` ใน `.bru`

## 4) วิธีตรวจว่าเหมือนต้นแบบ
นับจากบรรทัด `it(`/`test(` โดยประมาณ; path ใต้ `packages/bruno-electron/` ใช้เป็นรายการ case ให้เขียน `*_tests.blood` (ผมไม่ได้รันสักชุด)
| กลุ่ม | spec | case |
|---|---|---|
| ไฟล์ระบบ | `src/utils/filesystem.test.js`, `src/utils/tests/filesystem/`, `tests/utils/filesystem.spec.js` | ~46 |
| workspace | `tests/utils/workspace-config`, `workspace-startup`, `delete-workspace`; `src/utils/workspace-*.spec`, `src/store/tests/{default-workspace,workspace-environments}` | ~92 |
| ค่าตั้ง/ค่าลับ | `tests/utils/encryption`, `tests/store/*`, `src/store/tests/*`, `tests/cookies-store` | ~80 |
| collection/mount/transient | `src/ipc/{collection,collection-export,yml-migration}.spec`, `src/services/{mount,pool,transient}` | ~120 |
| recents | `src/services/recent-collections`, `src/app/recent-collections.spec` | ~75 |
| ค้นหา/scan | `src/services/{search,collection-scan,collection-search}`, `src/ipc/{search,collection-scan,collection-search}.spec` | ~310 |
| sqlite/logs | `src/ipc/sqlite.spec`, `src/services/{sqlite,request-logs}`, `packages/bruno-sqlite/tests/` (ยังไม่ได้นับ) | ~75 |
| AI | `src/ipc/ai/*.spec.js` | ~170 |
| git/snapshot | `src/utils/git.spec`, `src/ipc/git.spec`, `tests/services/snapshot-*` | ~39 |

- e2e ใช้เป็นรายการพฤติกรรม (จำนวนไฟล์ใน `e2e/tests/`): collection 74, environments 65, sidebar 40, workspace 22, open-collection-modal 16, naming-collisions 14, snapshots 13, preferences 9, shortcuts 9, transient-requests 6, mounting 4, onboarding 2
- ตัวอย่างไฟล์: `packages/bruno-tests/{collection,yml-collection,workspaces}` คัดลอกไป temp ก่อนทดสอบ แล้ว diff ว่าไฟล์ที่ไม่แก้ไม่เปลี่ยน
- ทุกการทดสอบค่าลับใช้ค่าปลอม และ userData ชั่วคราว

## 5) ชิ้นงานที่เสนอ (โฟลเดอร์ที่รากของ bruno-blood ไม่ซ้อนกัน)
ก่อนแตกงาน: repo ยังไม่มี commit (สร้าง worktree ไม่ได้) และ `package.blood` เป็นไฟล์ร่วม ให้คนประสานงานคนเดียวแก้ dependency
ชิ้นเหล่านี้เป็นตรรกะ (ไม่เรียก `ui`); หน้าจอให้หมวด UI หรือชิ้นแยกภายหลัง
| ชิ้น | ทำอะไร | โฟลเดอร์ | พึ่ง | ระดับ (เหตุผล) | เสร็จเมื่อ (`blood test` ผ่าน case) |
|---|---|---|---|---|---|
| P1 appdata | path, JSON store เขียน atomic, ไฟล์เสียไม่ถูกล้าง, instance lock | `appdata/` | — | ง่าย | เขียนค้างครึ่งทางไฟล์เดิมอยู่; lock ที่สองถูกปฏิเสธ |
| P2 settings | ค่าเริ่มต้น, merge, อ่าน `preferences.json` เดิม | `settings/` | P1 | ง่าย (schema ชัด) | default ตรง 3.2; round-trip |
| P3 secrets | Keychain + จำลอง, ค่าลับ env/cookie/oauth2/AI, ย้าย path | `secrets/` | P1 | กลาง (ความลับ) | ย้าย collection ค่าไม่หาย; ไม่มี plaintext บนดิสก์ |
| P4 fileops | สร้าง/เปลี่ยนชื่อ/ย้าย/คัดลอก/ลบ พร้อม `.lua`, path guard, ถังขยะ, เตือน `.lua` กำพร้า | `fileops/` | parser | ยาก (งานหายได้) | ทุกแถว 3.4 บน MemFs/TempDir; ล้มกลางทางไฟล์ไม่หาย |
| P5 workspace | `workspace.yml`, default, zip, `.gitignore`, onboarding | `workspace/` | P1, P4 | กลาง | เปิดตัวอย่างแล้วเขียนกลับ; ปฏิเสธ zip symlink หนี |
| P6 environment | CRUD env/global/.env, ลำดับ precedence | `environment/` | parser, P3 | กลาง (ตกลงขอบกับชิ้นตัวแปรของหมวดอื่น) | ค่าลับไม่ลงไฟล์ env; `.env` > OS |
| P7 sync | tree, index cache, watch, conflict state | `sync/` | parser, P1 | ยาก (race) | `verify` model: ไม่มีทางที่ draft หายหรือทับโดยไม่ถาม |
| P8 session | snapshot, recents, draft ตอนปิด, transient | `session/` | P1, P7 | กลาง | อ่าน snapshot ตัวอย่างได้; จำกัด 50; ไดรฟ์ถอดไม่ลบ |
| P9 search | ค้น collection + index | `search/` | P7 | กลาง | ผลตรง case ของ `search.spec`; ยกเลิกได้ |
| P10 discover | หา collection ทั่วเครื่อง | `discover/` | — | กลาง (กรณีขอบมาก) | case `walk/scan` บน MemFs |
| P11 history | request logs ใน SQLite + ไฟล์ล้น | `history/` | P1 | กลาง | ล้างตอนเปิด; >1 MiB ลงไฟล์ 0600 |
| P12 terminal | pty session | `terminal/` | — | กลาง (pty ใหม่) | รัน `echo` อ่านผลได้, resize, kill ครบ |
| P13 git | clone, remote, SSH key, status/diff/log | `git/` | P5 | กลาง | repo ทดสอบ local; URL ขึ้นต้น `-` ถูกปฏิเสธ |
| P14 ai | provider, stream, redaction, chat tools, autocomplete | `ai/` | P2, P3, http | ยาก (XL แบ่ง core / chat / Copilot ได้) | redaction ครบ case ของ `context.spec` กับ server จำลอง |
| P15 migrate | `.bru` → `.yml` | `migrate/` | parser, P4 | กลาง | ล้มกลางทาง rollback ครบ |
ชื่อ domain `git`, `terminal` อาจชน package ของ Blood ที่ชื่อเดียวกัน (namespace เป็น `bruno_blood.git`; ยังไม่ได้ตรวจว่า compile ได้)

## 6) คำถามถึง user
| # | คำถาม | ตัวเลือก | แนะนำ |
|---|---|---|---|
| Q1 | ข้อมูลเดิมของ Bruno ในเครื่อง | ก) นำเข้าครั้งเดียวเฉพาะที่ไม่ลับ ค่าลับกรอกใหม่ ข) ถอดค่าลับเดิมด้วย (เขียน AES-CBC + อ่าน Keychain ของ Bruno) ค) เริ่มใหม่หมด | ก |
| Q2 | "ใช้งานจริง" (ที่สั่งล่าสุด) ขัดกับ goals ("ไม่ใช่เพื่องานจริงที่มีข้อมูลลับ"; crypto/TLS ยังไม่ audit) | ก) ใช้จริงแต่ห้ามข้อมูลลับ ข) ใช้จริงรวมค่าลับ (ต้องยอมรับความเสี่ยง) | ก และอัปเดต goals |
| Q3 | Git นอกเหนือ clone ไม่มีหน้าจอในต้นแบบ แต่ goals ต้องทำ status/diff/commit/push/pull | ก) ออกแบบ panel เล็กของเราเอง ข) ตัดออกจากเกณฑ์เสร็จ เหลือเท่าต้นแบบ | ข |
| Q4 | ข่าวแจ้งจาก server ของ Bruno | ก) ไม่ทำ ข) ทำ | ก |
| Q5 | จุดอ่อนทำงานหายของต้นแบบ (ข้อ 3.4-3.5) | ก) แก้: เตือน conflict, ลบลงถังขยะ, atomic write, ย้ายค่าลับตาม, ฆ่า terminal หลังยืนยัน ข) เหมือนเดิมเป๊ะ | ก (หน้าตาเดิม) |
| Q6 | แปลง `.bru`→`.yml` ที่แก้ path ในสคริปต์ | ก) ไม่แตะสคริปต์ (แก้เฉพาะใน `.lua`) ข) ทำเหมือนเดิม | ก |
| Q7 | AI provider รอบแรก (goals: ทำทั้งแอป จึงถามแค่ลำดับ) | ก) OpenAI-compatible + Anthropic ก่อน Copilot ทีหลัง ข) ครบพร้อมกัน | ก |

## ยังไม่ได้ตรวจ
`E/utils/git.js` เนื้อใน (ดูแค่รายชื่อ+clone/SSH), `copilot.js` ครึ่งท้าย, `chat-prompts/script-prompts/autocomplete-prompts`, OAuth2 handlers ใน `collection.js:2085-2260`, `S/statements/*.sql` เนื้อใน, หน้าจอ devtools/AI ฝั่ง renderer, ความสามารถ Blood จริง (ดูแค่ signature/guide ยังไม่ compile)
