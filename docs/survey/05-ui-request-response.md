# สำรวจ 05: หน้าจอ request และ response

ต้นแบบ commit `820a6da8d` · คำย่อ path: `A/` = `packages/bruno-app/src/` · `C/` = `A/components/` · `E/` = `packages/bruno-electron/src/`
`*` = `docs/goals.md` ยังไม่ได้พูดถึง · ขนาด S/M/L/XL · วิธีตรวจของผู้สำรวจ: อ่านโค้ดอย่างเดียว ไม่ได้รันอะไร

## 1. สรุป

- งานเสี่ยงสุดคือช่องแก้โค้ด: `ui.editor` บน desktop ไม่มีสีรายช่วง ต้องเขียน widget เองจาก `on_input` + `paint_text` + `ui.doc` แทบทุกหน้าพึ่งตัวนี้ ต้องทำ spike ก่อน
- ต้นฉบับพึ่ง CodeMirror 5 (โค้ดรอบ editor ราว 12,000 บรรทัด) และ Blood ไม่มี lexer ของ XML/HTML/GraphQL/Lua/YAML/Markdown/proto
- response ใหญ่: อ่านเข้า memory ทั้งก้อน, เกิน 10MB (ตั้งได้ถึง 500MB) ไม่แสดงเอง, เกิน 50MB ไม่จัดรูป, บรรทัดเกิน 20,000 ตัวอักษรปิดความสามารถ editor
- พึ่ง webview: HTML preview และ App (request/collection) · ไม่พบ `<iframe>` · PDF/เสียง/วิดีโอ/rich text พึ่ง engine ของ browser
- Docs เป็น editor แบบ WYSIWYG (Tiptap ราว 4,400 บรรทัดรวมเทสต์) goals พูดถึงแค่การวาด Markdown
- ช่อง Assert และ Vars แบบ post-response เป็น JavaScript expression ซึ่งชนกับการตัดสินใจใช้ Lua ต้องถาม user

## 2. รายการฟีเจอร์

### 2.1 ช่องแก้ข้อความ

| ฟีเจอร์ | พฤติกรรมที่ต้องเหมือนเดิม | ต้นแบบ | ขนาด | ต้องมีก่อน | Blood: ใช้/ขาด |
|---|---|---|---|---|---|
| แกน editor | หลายบรรทัด, เลขบรรทัด, wrap (ค่าเริ่ม true), tab 2 ช่อง, เมาส์เลือก, clipboard, undo/redo, ปิดวงเล็บอัตโนมัติ, จับคู่วงเล็บ, read-only | `C/CodeEditor/index.js:56` | XL | spike | มี `ui.doc`, `ui.VList`, clipboard · ขาด widget ที่มีสี |
| สี syntax | json, xml, html, js, text, graphql, yaml, shell, sql, proto, markdown และภาษาของ Generate code | `A/utils/codemirror/setup.js` | L | แกน | `syntax` มี Json/Python/Shell/C ฯลฯ · ขาด XML, HTML, GraphQL, Lua, YAML, MD, proto |
| ค้นหา/แทนที่* | regex, case, ทั้งคำ, Cmd+F, Cmd+Alt+F/Ctrl+H, Esc, ดึงคำจาก selection บรรทัดเดียว, ไฮไลต์สูงสุด 99,999 แต่ replace all ไม่จำกัด | `C/CodeMirrorSearch/searchUtils.js:1`, `index.js:301` | M | แกน | `regex`, SIMD search |
| พับโค้ด* | gutter พับได้, ป้ายจำนวนสมาชิก (JSON/XML), พับ/คลายทั้งหมด (Ctrl/Cmd+Y / +I) | `C/CodeEditor/index.js:85,207` | M | แกน, สี | ต้องเขียนเอง |
| lint* | JSON: ยอมคอมเมนต์และ `{{var}}`; สคริปต์ใช้ JSHINT ต้องเปลี่ยนเป็นตรวจ syntax Lua; tooltip ที่ gutter | `C/CodeEditor/index.js`, `A/utils/codemirror/lint-errors.js` | M | แกน | `std.json`, `lua` |
| โหมดบรรทัดยาว* | บรรทัด >20,000 ปิด เลขบรรทัด/สี/วงเล็บ/พับ/lint/เติมคำ/tooltip และมีปุ่มเปิดกลับ | `A/utils/common/long-lines.js:1`, `C/CodeEditor/StatusBar/` | S | แกน | - |
| จำสถานะมุมมอง* | ต่อ docKey: fold, cursor, selection, undo, scrollY; คืน undo เฉพาะเมื่อความยาวเนื้อหาตรง | `C/CodeEditor/state-persistence.js:21,89,100` | S | แกน | เก็บใน state/`sql.sqlite` |
| สีตัวแปร | `{{name}}` ถูก/ผิด/prompt, `$mock` ที่รู้จัก, `:param` ใน URL | `A/utils/common/codemirror.js:24` | M | แกน, ตัว resolve ตัวแปร | ต้องเขียนเอง |
| เติมคำ | ดู 3.2 | `A/utils/codemirror/autocomplete.js:16,29` | L | สีตัวแปร | `fuzzy` ใช้ได้แต่ต้นแบบมีลำดับของตัวเอง |
| tooltip ตัวแปร* | hover เห็นค่า+scope, ปิดค่าลับ, คัดลอก, แก้ค่าใน tooltip, สร้างตัวแปรใหม่เลือก scope+Secret | `A/utils/codemirror/brunoVarInfo.js:114-160`, `addToScopeSwitcher.js` | L | สีตัวแปร, เขียน env | ต้องเขียน popover ที่มี editor ซ้อน |
| Set as variable* | คลิกขวาบน selection (request และ response) | `A/utils/codemirror/selection.js`, `C/SetAsVariablePopover/` | S | แกน, เขียน env | `on_right_click` |
| คลิก URL* | Cmd/Ctrl+คลิกในช่องแก้เปิดภายนอก; คลิกใน response เปิดเป็น request ชั่วคราวชนิดเดียวกัน | `A/utils/codemirror/linkAware.js`, `linkClickHandler.js` | S | แกน, แท็บ | `ui.desktop.open_url` |
| AI ghost text | เฉพาะช่องสคริปต์เมื่อเปิด AI | `A/utils/codemirror/aiGhostText.js` | M | แกน, AI | `http` |
| ช่องบรรทัดเดียว | Enter = ส่ง, Alt+Enter ขึ้นบรรทัด (ถ้าอนุญาต), newline แสดง `↲`, สีตัวแปร+เติมคำ (trigger `{`), ค่าลับแสดง `*` + ปุ่มตา | `C/SingleLineEditor/index.js:39,75` | L | แกน | ใช้แกนเดียวกัน (`ui.field` ไม่มีสี) |
| MultiLineEditor | ช่องค่าในตารางที่ขยายหลายบรรทัด | `C/MultiLineEditor/index.js` | M | ช่องบรรทัดเดียว | ใช้แกนเดียวกัน |

### 2.2 ฝั่ง request

| ฟีเจอร์ | พฤติกรรมที่ต้องเหมือนเดิม | ต้นแบบ | ขนาด | ต้องมีก่อน | Blood |
|---|---|---|---|---|---|
| โครงแท็บ request + split pane | แนวนอน/ตั้ง, ลากแบ่ง (min ซ้าย 350 ขวา 490 บนล่าง 150), ดับเบิลคลิกคืนค่า, ยุบ/ขยายเมื่อลากชิดขอบ, จำขนาดต่อแท็บ, สถานะ loading/not found/partial | `C/RequestTabPanel/index.js:55-62` | L | widget, store แท็บ | ไม่พบ split pane ใน `ui.kit` |
| URL bar HTTP/GraphQL | method 9 ตัว + กำหนดเอง (ตัวใหญ่), Save, Send/Cancel (รวมตอน stream), Generate code | `C/RequestPane/QueryUrl/index.js`, `HttpMethodSelector/index.js:7` | M | ช่องบรรทัดเดียว | - |
| วาง cURL* | วางข้อความขึ้นต้น `curl ` แปลงเป็น method/header/body/auth | `C/RequestPane/QueryUrl/index.js:106`, `A/utils/curl/` | M | URL bar, ตัว parse curl | ต้องเขียน parser |
| แท็บ HTTP | Params, Body, Headers, Auth, Vars, Script, Assert, Tests, Docs, App, Settings + ตัวนับ/จุดบอกสถานะ + จุดแดงเมื่อ error | `C/RequestPane/HttpRequestPane/index.js:25,103` | M | โครงแท็บ | `ui.kit.tabs` |
| ตาราง key/value* | ดู 3.4 | `C/EditableTable/index.js:13-14` | L | ช่องบรรทัดเดียว | ไม่พบ table ใน `ui.kit`; `ui.VList` |
| Bulk edit* | `ชื่อ:ค่า` ต่อบรรทัด, `//` = ปิด, รักษา uid/description | `A/utils/common/bulkKeyValueUtils.js:1-18` | S | แกน, ตาราง | - |
| Params | query + path (`:name` มาจาก URL ชื่อแก้ไม่ได้) ซิงก์สองทางกับ URL | `C/RequestPane/QueryParams/` | M | ตาราง, ตัว parse URL | - |
| Headers* | เติมชื่อ header/MIME, ส่วน "Inherited & Runtime Headers" ปิดรายตัวได้ (`omitHeaders`) | `C/RequestPane/RequestHeaders/` | M | ตาราง, merge collection/folder | - |
| Body mode | Multipart, FormUrlEncoded, JSON, XML, TEXT, SPARQL, File, None | `C/BodyModeSelector/index.js:11` | S | - | `ui.kit.menu` |
| Body raw + Prettify | JSON (คง `{{var}}`), XML; ปุ่มลัด prettify | `C/RequestPane/RequestBody/RequestBodyMode/index.js:66` | M | แกน | ต้องเขียนตัวจัดรูปที่ไม่เสียตัวเลขใหญ่ |
| Multipart | ค่าข้อความหรือหลายไฟล์ (chip), เดา Content-Type, path สัมพัทธ์ถ้าอยู่ใน collection | `C/RequestPane/MultipartFormParams/`, `C/MultipartFileChipsCell/` | M | ตาราง | `ui.desktop.open_files` |
| File body | หลายแถว เลือกส่งได้แถวเดียว, เตือนไฟล์หาย | `C/RequestPane/FileBody/`, `C/FilePickerEditor/` | S | ตาราง | เหมือนบน |
| Auth 12 โหมด | awsv4, basic, bearer, digest, ntlm, oauth1, oauth2, wsse, apikey, edgegrid, inherit (บอกที่มา+read-only), none | `C/RequestPane/Auth/` | L | ช่องบรรทัดเดียว | - |
| OAuth2 UI* (ส่วนปุ่ม) | 4 grant, Get/Refresh/Clear Cache/Cancel, ดู token และ JWT, เวลาหมดอายุ, additional params | `C/RequestPane/Auth/OAuth2/` | L | Auth, flow OAuth2 | เบราว์เซอร์เครื่อง + localhost |
| เตือนค่าลับ* | เตือนเมื่อพิมพ์ค่าลับตรง ๆ หรืออ้างตัวแปรไม่ลับ | `C/SensitiveFieldWarning/` | S | Auth | ยังไม่ได้ตรวจกฎละเอียด |
| Vars | pre-request (ค่า + ชนิดข้อมูล) และ post-response (Expr), ตรวจชื่อตัวแปร | `C/RequestPane/Vars/`, `C/DataTypeSelector/` | M | ตาราง | ดูคำถาม 1 |
| Assert | Expr + operator (เก็บรวมในค่า `"eq 200"`, ค่าเริ่ม eq) | `C/RequestPane/Assertions/index.js:34`, `AssertionOperator/index.js:36` | M | ตาราง | ดูคำถาม 1 |
| Script / Tests | แท็บย่อย pre/post + tests; ต้องอ่าน/เขียน `.lua` ตาม goals | `C/RequestPane/Script/`, `Tests/` | M | แกน, lexer Lua | `lua` |
| Settings | tags, encodeUrl, followRedirects, forwardAuthorizationHeader, maxRedirects, timeout, enableApp | `C/RequestPane/Settings/` | S | - | `ui.kit.switch` |
| Prompt variable* | `{{?ชื่อ}}` เปิด dialog ถามก่อนส่ง | `A/providers/PromptVariables/`, `C/RequestPane/PromptVariables/` | S | ตัวส่ง | goals พูดถึง prompt แล้ว (แถวตัวแปร) |
| File mode* | แก้ไฟล์ request ดิบทั้งไฟล์ | `C/FileEditor/index.js` | S | แกน | - |
| GraphQL pane | Query, Headers, Auth, Vars, Script, Assert, Tests, Docs, Settings; ช่อง variables พับ/ปรับสูงได้ | `C/RequestPane/GraphQLRequestPane/`, `GraphQLVariables/` | M | โครง HTTP | - |
| GraphQL schema | โหลดจาก introspection หรือไฟล์, cache ตาม endpoint, เติมคำ/lint/hover/กระโดดไป docs/prettify | `C/RequestPane/QueryEditor/`, `GraphQLSchemaActions/useGraphqlSchema.js:27` | XL | แกน | ต้องเขียน parser + type system เอง |
| Query Builder* + Docs explorer | ต้นไม้ติ๊กเลือก field/args, ค้นหา, กว้าง 200-600 (ค่าเริ่ม 320); หน้าเอกสาร schema | `C/RequestPane/QueryBuilder/`, `A/utils/graphql/queryBuilder.js`, `packages/bruno-graphql-docs` | L | schema | ต้องเขียนเอง |
| gRPC pane | เลือก method (reflection หรือ .proto + import path), หลายข้อความ, ส่งทีละข้อความ, จบ/ยกเลิก stream, Format, สร้างตัวอย่าง, grpcurl*; แท็บ Message/Metadata/Auth/Script/Docs | `C/RequestPane/GrpcQueryUrl/`, `GrpcBody/`, `GrpcRequestPane/`, `GrpcScript/` | L | แกน, ตาราง, gRPC | `grpc`; ต้องอ่าน `.proto`/reflection เอง |
| WebSocket pane | connect/disconnect, เช็กสถานะทุก 2s, URL เปลี่ยน (debounce 400ms) ตัดการต่อ, หลายข้อความมีชื่อ (json/xml/text), Settings | `C/RequestPane/WsQueryUrl/index.js:37,63`, `WsBody/`, `WSSettingsPane/` | M | แกน, ตาราง, WS | `http` |

### 2.3 ฝั่ง response และหน้าอื่น

| ฟีเจอร์ | พฤติกรรมที่ต้องเหมือนเดิม | ต้นแบบ | ขนาด | ต้องมีก่อน | Blood |
|---|---|---|---|---|---|
| โครง response | แท็บ Response/Headers/Timeline/Tests, แถบ status+เวลา+ขนาด, placeholder, overlay ระหว่างโหลด+ยกเลิก, skipped | `C/ResponsePane/index.js:133,168` | M | โครงแท็บ | - |
| เลือกรูปแบบแสดง | JSON, HTML, XML, JavaScript, Raw, Hex, Base64 + สลับ Preview; ดู 3.5 | `A/utils/response/index.js:8,354,366` | M | แกน | - |
| มุมมองข้อความ + กรอง* | editor read-only; กรอง JSONPath | `C/ResponsePane/QueryResult/index.js:145` | M | แกน, JSONPath | ต้องเขียน JSONPath |
| ต้นไม้ JSON / XML* | พับได้, โหลดทีละ 200, คัดลอกรายโหนด, XML พังขึ้น banner | `.../QueryResultPreview/JsonPreview.js`, `XmlPreview/index.js:8,98` | M | virtual list | `std.json`, `xml.Scanner` |
| รูปภาพ | แสดงตาม magic number | `.../QueryResultPreview/index.js:86` | S | โครง | `image` (ไม่มี AVIF, ICO), `svg` |
| HTML เป็นหน้าเว็บ (⛔) | ต้นแบบใช้ webview; ของเราเปิดโค้ดหรือเบราว์เซอร์ | `.../HtmlPreview.js:46` | S | - | `ui.desktop.open_url` |
| PDF (⛔) / เสียง* / วิดีโอ* | ต้นแบบแสดง/เล่นในแอป | `.../index.js:89,100,105` | S | - | ไม่พบตัวเล่นวิดีโอ; เสียงมีแค่ decode WAV |
| Headers | ตาราง + จำนวน, จำ scroll | `C/ResponsePane/ResponseHeaders/` | S | โครง | - |
| Timeline* (goals มีแค่ชื่อ) | ดู 3.6 | `C/ResponsePane/Timeline/` | L | โครง, มุมมองข้อความ, ที่เก็บประวัติ | `sql.sqlite` |
| Tests | 4 หมวด pre-request/tests/post-response/assertions พร้อมผ่าน/ตก | `C/ResponsePane/TestResults/` | S | โครง, ผล Lua | - |
| ปุ่มจัดการ response* | copy ตามรูปแบบที่เลือก, save to file, clear, สลับ layout | `C/ResponsePane/ResponsePaneActions/`, `E/ipc/network/index.js:2391` | S | โครง | `ui.desktop.save_file` |
| การ์ด error / ตัวแปรไม่ถูกแทน* | รวม error, กระโดดไปบรรทัดสคริปต์ (กะพริบ 3s), รายชื่อตัวแปรค้าง | `C/ResponsePane/ResponseErrorsCard/`, `UnresolvedVariablesInfo/` | M | โครง, แกน | - |
| ข้อความ stream (WS/SSE) | รายการ virtual, เข้า/ออก/info/error, ชื่อ event ของ SSE, กางดูแต่ละข้อความเลือกรูปแบบเอง, เลื่อนตามท้ายจนผู้ใช้เลื่อนขึ้น, เรียงลำดับ | `C/ResponsePane/WsResponsePane/WSMessagesList/index.js:200-226` | M | แกน, virtual list | `http` SSE/WS |
| gRPC response | Response/Metadata/Trailers/Timeline/Tests, หลายข้อความจาก server | `C/ResponsePane/GrpcResponsePane/` | M | โครง, แกน | `grpc` |
| Response Example* | บันทึก response เป็นตัวอย่าง (<5MB, ไม่ใช่ stream), เปิดเป็นแท็บแก้ request/status/headers/body, ปุ่ม Try สร้าง request ใหม่, generate code | `C/ResponseExample/`, `C/ResponsePane/ResponseBookmark/index.js:35` | L | ตาราง, แกน, ตัวเขียนไฟล์ | - |
| Runner UI | เลือก/ลากเรียง request, กรอง tag, delay, รัน/ยกเลิก/รันซ้ำ/reset, กรอง All/Passed/Failed/Skipped, คลิกดู response | `C/RunnerResults/index.jsx`, `RunConfigurationPanel/index.jsx` | L | runner engine, โครง response | - |
| Docs (Markdown) | ดูแบบวาดแล้ว ดับเบิลคลิกแก้; editor WYSIWYG มี heading, ลิสต์, task, ตาราง, code block, ลิงก์, รูป path สัมพัทธ์, raw HTML + โหมด Markdown ดิบ | `C/Documentation/`, `C/MarkDown/index.jsx`, `A/ui/RichTextEditor/` | XL (แบบเต็ม) / M (ดู+แก้ดิบ) | แกน | `md.Batch`, `md.Inlines`; ไม่วาด HTML |
| Generate code | ดู 3.7 | `C/Sidebar/Collections/Collection/CollectionItem/GenerateCodeItem/` | L | แกน read-only, interpolation, auth | ต้องเขียนเอง |
| AI Assist* (popover) | ในช่อง script/tests/docs/app: prompt สำเร็จรูป, preview, แทนที่เนื้อหา | `C/AIAssist/index.js:11,65` | M | AI client | `http` |
| AI Chat sidebar* (goals มีแค่ "ผู้ช่วย AI") | กว้าง 420 (340-720), ประวัติ, เลือก model, diff accept/reject, หน้าต่างแยก | `C/AiChatSidebar/index.js:65,191` | XL | แกน, AI client, ประวัติ | `diff`, `ui.app.Shell.window` |
| Collection/Request App (⛔) | ต้องตัดสินว่าจะแสดงโค้ดอย่างไร | `C/CollectionApp/`, `C/AppView/`, `C/AppWebviewPane/`, `C/AppPreviewKeepAlive/` | S | - | ไม่มี webview |

## 3. รายละเอียดที่พลาดง่าย

### 3.1 CodeEditor: วันแรกกับภายหลัง (คำตอบข้อ 1)

- **จำเป็นวันแรก**: พิมพ์/ลบ/เลือกด้วยคีย์และเมาส์, ภาษาไทยและ IME (caret ต้องเดินทีละ grapheme ไม่ใช่ทีละ byte/codepoint), clipboard, undo/redo, scroll แบบวาดเฉพาะบรรทัดที่เห็น, เลขบรรทัด, wrap, read-only, สี JSON/XML, สี `{{var}}`, ค้นหา, กันบรรทัดยาว, ปุ่มลัด save/send (Cmd+Enter ใน editor ต้องปล่อยให้ keybinding กลาง)
- **ตามมาได้**: พับ, lint, เติมคำ, tooltip, วงเล็บอัตโนมัติ, จำสถานะ, คลิก URL, set as variable, multi-cursor (keymap `sublime`), สีภาษาอื่น, ghost text, GraphQL แบบรู้ schema
- ออกแบบโครงข้อมูลให้รองรับหลาย selection ตั้งแต่แรก แม้ยังไม่เปิดใช้
- จุดเรียก CodeEditor: ApiSpec/SpecViewer, BulkEditor, CollectionApp, Collection/Folder Script+Tests, Documentation, DotEnv raw, FileEditor, MockServer try result, MultiLineEditor, AppCodeEditor, GraphQLVariables, GrpcBody, grpcurl modal, GrpcScript, RequestBody, Script, Tests, WsBody, ResponseExample (req+res), GrpcQueryResult, QueryResultPreview, WSMessagesList, GenerateCode, VariablesSidebar · `QueryEditor` (GraphQL) ใช้ CodeMirror ตรง
- `docKey` เปลี่ยน = สลับแท็บ (โหลดสถานะใหม่); key เดิมแต่ค่าจากนอกเปลี่ยน = ตั้งค่าใหม่ รักษา cursor และล้างสถานะที่เก็บ
- Blood: `ui.InputKind` มี `Text`, `Composing{text,caret}`, `Key`, `Down{clicks}`, `Wheel`; `paint_text` ได้สีเดียวต่อครั้ง; มี `ui.Window.set_ime_cursor` (ยังไม่ได้ลองว่า widget บน `ui.app` เรียกได้สะดวกไหม); `ui.doc.HistoryLimit` ค่าเริ่ม 64 edit / 1 MiB ต้องตั้งเพิ่ม

### 3.2 เติมคำ

- trigger `{{` ใน editor, `{` เดียวในช่องบรรทัดเดียว; เรียกเองด้วย Option+Space (mac) / Ctrl+Space; ปิด `}}` ให้
- ลำดับ scope: GLOBAL, COLLECTION, ENVIRONMENT, FOLDER, REQUEST, RUNTIME, PROCESS_ENV, OAUTH2, DYNAMIC (`$...`); `process.env.` เติมทีละท่อน
- hint ของ API สคริปต์ (`req`/`res`/`bru`) พร้อมแผงเอกสาร ต้องเปลี่ยนเป็น API ฝั่ง Lua; ชื่อ header และ MIME อยู่ `A/utils/codemirror/autocompleteConstants.js`

### 3.3 Request

- กดส่งซ้ำระหว่าง sending/queued ไม่ส่ง; ข้อความตรวจ: URL gRPC ว่าง, ยังไม่เลือก method, URL WS ว่าง (`C/RequestTabPanel/index.js:592`)
- เปิด console แนวตั้งแล้วแผงบนหดเหลือ 200; sidebar ขวา dock แล้ว response ยุบ
- URL ถูก trim โดยรักษาตำแหน่ง cursor
- apikey ค่าเริ่ม placement = header; edgegrid `maxBodySize` 131072; OAuth1 signature ค่าเริ่ม HMAC-SHA1 (RSA ใช้ private key เป็นข้อความหรือไฟล์)
- OAuth2 ค่าเริ่ม: grant `authorization_code`, credentialsPlacement `body`, credentialsId `credentials`, tokenPlacement `header`, prefix `Bearer`, queryKey `access_token`, tokenSource `access_token` (`C/RequestPane/Auth/OAuth2/GrantTypeSelector/index.js:39-58`); auto refresh ปิดใช้ถ้าไม่มี refresh URL
- JSON lint แทน `{{var}}` ด้วย 1 และตัดคอมเมนต์ก่อน ห้ามขึ้น error กับ JSON ที่มีคอมเมนต์ · การตัดคอมเมนต์ตอนส่ง: ยังไม่ได้ตรวจ

### 3.4 ตาราง

- มีแถวว่างท้ายเสมอ 1 แถว, แถวว่างไม่บันทึก, checkbox เปิด/ปิด, ลบ, ลากเรียง, ปรับกว้างคอลัมน์ (เก็บเป็น % ต่อแท็บ, ต่ำสุด 80px, สูงแถว 35), คอลัมน์ description, error รายแถว, แถวหัวข้อเต็มความกว้าง, เลื่อนไปแถวที่ถูก focus และกะพริบ, เรียงตามคอลัมน์ (ระหว่างเรียงห้ามลาก)

### 3.5 response ใหญ่และรูปแบบ (คำตอบข้อ 2)

| จุด | ขีดจำกัด | พฤติกรรม | ต้นแบบ |
|---|---|---|---|
| รับข้อมูล | ไม่พบเพดานในไฟล์ที่ค้น | อ่านทั้งก้อนเข้า memory, ส่งให้หน้าจอเป็น base64 | `E/ipc/network/prepare-request.js:424` |
| preview | ค่าเริ่ม 10MB, ตั้งได้ถึง 500MB | เกิน = หน้าเตือน View/Download/Copy | `packages/bruno-common/src/constants.ts:6,8`, `C/ResponsePane/QueryResult/index.js:114` |
| เกิน 500MB หรือ body ถูกกันไว้ | - | View และ Copy กดไม่ได้ เหลือ Download | `C/ResponsePane/LargeResponseWarning/index.js:17` |
| จัดรูป | >50MB | ไม่ decode/ไม่ prettify แสดงข้อมูลเดิม | `A/utils/common/index.js:238,249` |
| บรรทัดยาว | >20,000 | editor โหมดลด | `A/utils/common/long-lines.js:1` |
| ต้นไม้ | ทีละ 200 | โหลดเพิ่มเมื่อเลื่อนถึง; JSON กางชั้นเดียว | `A/hooks/useChunkedReveal/index.js:3` |
| บันทึกเป็น example | >=5MB | ปุ่มกดไม่ได้ | `C/ResponsePane/ResponseBookmark/index.js:35` |
| ประวัติใน SQLite | > ค่า preview | ไม่โหลด body; บันทึกไฟล์จากที่เก็บได้ | `E/services/request-logs/parts.js:89-105` |
| รายการประวัติ | หน้าละ 200 | เลื่อนแล้วโหลดเพิ่ม | `A/utils/request-logs/index.js:36` |
| SSE/WS | ไม่จำกัด | ต่อ buffer ใหม่ทั้งก้อนทุก chunk (ช้าแบบ O(n^2)) ของเราควร append และมีเพดาน | `A/providers/ReduxStore/slices/collections/index.js:4056,4186` |

- ค่าเริ่มตาม content-type: html = preview; json/`+json`, xml/`+xml`, javascript = editor; image/audio/video/pdf = base64+preview; อื่น = raw · content-type เปลี่ยนจึงรีเซ็ต มิฉะนั้นจำต่อแท็บ
- ชนิดจริงดูจาก magic number ก่อน (`A/utils/response/index.js:214`); ข้อความ = ตัวอักษรอ่านได้ >85% ของ 512 byte แรก; SVG ถือเป็นข้อความ; ไบนารีมีแค่ Raw/Hex/Base64
- กรองใช้จริงเฉพาะ JSON ในโหมด editor (`QueryResult/index.js:145`) แม้ component มีข้อความ XPath
- charset: ถอดตาม `charset=` ด้วย iconv ไม่รู้จักใช้ UTF-8, ตัด BOM (`E/utils/common.js:90-113`) · ค้น `std.sig`/`pkg.sig` ไม่พบตัวถอด TIS-620/latin1/Shift-JIS (มีแต่ UTF-16)
- ตัวเลขเกิน 2^53 ต้องคงทุกหลักในมุมมองข้อความ: จัดรูปจากข้อความดิบ ห้าม parse แล้วเขียนใหม่

### 3.6 Timeline

- รวม request หลัก, request ที่สคริปต์ยิง (pre/post; tests นับเป็น post), OAuth2 (แตกเป็น sub-call) เรียงใหม่สุดก่อน; ชิปกรองแสดงเฉพาะเมื่อมีชนิดอื่น (`Timeline/buildEntries.js`)
- แต่ละรายการกางดู Request / Response / Network logs (dns, tls, timing, info, error); โหลด body เมื่อกาง; กดไปยังแหล่งสคริปต์ได้; มีปุ่ม Clear
- ข้อมูล network log ต้องมาจากชั้น HTTP ของเรา: `http` ของ Blood ให้รายละเอียด DNS/TLS/เวลาได้แค่ไหน ยังไม่ได้ตรวจ

### 3.7 Generate code

- ใช้ `httpsnippet` 3.0.10 · 40 ตัวเลือก / 20 ภาษา (รายชื่อจาก unpkg): c/libcurl; clojure/clj_http; crystal/native; csharp/httpclient,restsharp; go/native; http/1.1; java/asynchttp,nethttp,okhttp,unirest; javascript/axios,fetch,jquery,xhr; kotlin/okhttp; node/axios,fetch,native,request,unirest; objc/nsurlsession; ocaml/cohttp; php/curl,guzzle,http1,http2; powershell/restmethod,webrequest; python/python3,requests; r/httr; ruby/faraday,native; rust/reqwest; shell/curl,httpie,wget; swift/nsurlsession
- Shell-curl อยู่บนสุด (`A/utils/codegenerator/targets.js:3`); สวิตช์ Interpolate Variables (ปิด = แสดง `{{var}}` ตามพิมพ์); จำภาษาล่าสุด
- รวม header จาก collection/folder, resolve auth inherit, รวม Cookie เป็นตัวเดียว, curl เติม `--digest`/`--ntlm` (`GenerateCodeItem/utils/snippet-generator.js`)
- URL ผิดหรือมีตัวแปรค้าง (ตอนเปิด interpolate) แสดง "Invalid URL"

### 3.8 AI

- provider: OpenAI, Anthropic, GitHub Copilot, OpenAI-compatible; รูปแบบ API `chat-completions` / `responses` (`E/ipc/ai/providers.js:19-71`)
- tool ของ chat: read_content, write_content, read_response, search_variables, list_requests, search_requests; สูงสุด 8 ขั้น (`E/ipc/ai/chat.js:182-300`)
- ความเป็นส่วนตัว: `read_response` ส่งแค่โครงและชนิด ไม่ส่งค่าจริง; body ดิบในบริบทตัดที่ 8,000 ตัวอักษร (`E/ipc/ai/context.js:118`) ต้องรักษาข้อนี้
- prompt ของสคริปต์เขียนสำหรับ JavaScript ต้องเขียนใหม่สำหรับ Lua

### 3.9 สิ่งที่พึ่ง webview/iframe (คำตอบข้อ 4)

| จุด | ต้นแบบ | ผลในรุ่น Blood |
|---|---|---|
| HTML preview และรูปแบบ JavaScript (ใช้ preview-web เหมือนกัน) `javascript=yes` + ใส่ `<base href=URL>` | `HtmlPreview.js:46`, `A/utils/response/index.js:366` | ⛔ |
| Request App tab (`bru.ctx.*`) | `C/AppView/`, `C/AppWebviewPane/`, `E/app/app-documents.js` (scheme `bruno-app://`) | ⛔ |
| Collection/Folder App (ไฟล์ชนิด app) | `C/CollectionApp/`, `C/AppPreviewKeepAlive/` | ⛔ แต่ต้องไม่ทำไฟล์หาย |
| OAuth2 หน้าต่างในแอป (BrowserWindow) | `E/ipc/network/authorize-user-in-window.js:41` | เบราว์เซอร์เครื่อง + localhost |
| AI หน้าต่างแยก (`window.open` + portal ไม่ใช่ webview) | `C/AiChatSidebar/PopoutWindow/` | Blood มี signature หลายหน้าต่าง ยังไม่ได้ลอง |

ไม่พบ `<iframe>` ใน `A/` · ไม่ใช่ webview แต่พึ่ง browser: PDF (pdf.js), `<img>/<audio>/<video>`, Tiptap (contenteditable + raw HTML)

### 3.10 ลำดับพึ่งพา (คำตอบข้อ 3)

1. spike editor (พิสูจน์ได้/ไม่ได้ก่อนลงแรงอย่างอื่น)
2. ขนานได้ทันที ไม่ต้องมี UI: lexer สี, ตัวจัดรูป JSON/XML, JSONPath, bulk parser, ตัวต้นไม้ JSON/XML, parser cURL, generate code, GraphQL parser
3. theme/แท็บ/dialog/split pane (อาจเป็นของส่วนโครงหน้าต่าง) → แกน editor
4. สีตัวแปร + ช่องบรรทัดเดียว + ค้นหา → ตาราง
5. URL bar + แท็บ HTTP + body → แผง response + มุมมอง body (ได้แอปที่ส่ง request ใช้งานได้)
6. auth, vars/assert/script, เติมคำ, tooltip, timeline, tests
7. GraphQL, gRPC, WS/SSE, example, runner, docs, codegen, AI

ต้องมีจากส่วนอื่น (ตกลงสัญญากันก่อนแตกงาน): ชนิดข้อมูล request/response/draft, ตัว resolve ตัวแปรพร้อม scope, event ของการส่ง (เริ่ม/chunk/จบ/ยกเลิก/timeline), ผลเทสต์, preferences, keybinding, theme, store แท็บ

## 4. วิธีตรวจว่าเหมือนต้นแบบ

- เทสต์ e2e เดิม (อ่านเป็นสเปกพฤติกรรม รันกับ Blood ไม่ได้) ใน `e2e/tests/` จำนวน `.spec.ts`: request 76, websockets 20, auth 18, response 16, richtext-editor 16, runner 12, grpc 9, apps 7, graphql 5, autocomplete 5, code-editor 4, sse 4, variable-datatypes 4, interpolation 3, script-errors 3, variable-tooltip 2, asserts 2, และอย่างละ 1: codeeditor-state, codemirror-linkaware, editable-table, set-as-variable, ai-assist, ai-chat, unresolved-variables-info, protobuf, tabs
- unit spec ใน `packages/bruno-app/src` ที่ตรงขอบเขต (ค้นจากชื่อ) 49 ไฟล์ · ที่ใช้แปลงเป็นเทสต์ Blood ได้ตรง: `utils/codemirror/autocomplete.spec.js`, `brunoVarInfo.spec.js`, `selection.spec.js`, `linkAware.spec.js`, `C/CodeMirrorSearch/*.spec.js`, `GenerateCodeItem/utils/snippet-generator.spec.js` (ราว 88 เคส), `interpolation.spec.js`
- ไฟล์ตัวอย่าง: `packages/bruno-tests/collection` 246 `.bru` (โฟลเดอร์ `response-parsing/` มี BOM utf8/utf16, unsafe-int, JSON พัง, รูป, xml, html; `preview/`, `sse/`, `multipart/`, `file-binary/`), `packages/bruno-tests/yml-collection` 10 `.yml`
- server ตัวอย่าง: `packages/bruno-tests/src` (auth, echo, multipart, redirect, sse, ws, grpc, graphql, ntlm, large-payload) เป็น Node ต้องได้รับอนุญาตก่อนรันบนเครื่อง
- หน้าจอ: เทสต์ headless (`ui.Scene.open` + `ui.FakeShell` + `ui.OutlineText` ตาม `.claude/rules/blood.md` ยังไม่ได้ลอง) และให้คนเทียบภาพกับ Bruno จริงทั้งธีมมืด/สว่าง · การพิมพ์ไทยต้องให้คนทดสอบ

## 5. ชิ้นงานที่เสนอ

ชื่อโฟลเดอร์ปรับได้ แต่ห้ามสองชิ้นเขียนโฟลเดอร์เดียวกัน · `request_view/` ชั้นบนเป็นของ U7 โฟลเดอร์ย่อยเป็นของชิ้นที่ระบุ · ไม่ใช้ชื่อ `syntax/` เพราะชนกับ package ของ Blood

| ชิ้น | ทำอะไร | โฟลเดอร์ | รอ | ยาก (เหตุผล) | เสร็จเมื่อ |
|---|---|---|---|---|---|
| U0 spike editor | วาดข้อความหลายสี, caret, เลือก, scroll, IME ไทย, ไฟล์ 10MB | `editor/spike/` | - | ยาก (ยังไม่เคยมีใครลอง) | `blood check` ผ่าน, user พิมพ์ไทยได้ถูก, บันทึกผลและข้อจำกัดลง `.claude/knowledge/` |
| U1 แกน editor | แก้ข้อความ, undo, wrap, เลขบรรทัด, read-only, ปุ่มลัด | `editor/core/` | U0 | ยาก (ทุกหน้าพึ่ง) | เทสต์ operation + grapheme ไทย + headless ผ่าน |
| U2 lexer สี | XML, HTML, GraphQL, Lua, YAML, MD, proto, JSON | `highlight/` | - | กลาง (ตรรกะล้วน) | เทสต์ token ต่อภาษา + ไม่ล้มกับข้อความครึ่ง ๆ |
| U3 ค้นหา/พับ/lint/บรรทัดยาว/จัดรูป | ตามตาราง 2.1 | `editor/tools/` | U1, U2 | กลาง | ย้ายเคสจาก spec ค้นหาครบ, JSON+XML จัดรูปคงตัวเลขและ `{{var}}` |
| U4 ช่วยเรื่องตัวแปร | สี `{{}}`, เติมคำ, tooltip แก้ค่า, set as variable | `editor/assist/` | U1, ตัว resolve | ยาก (scope, ค่าลับ, popover ซ้อน editor) | เคสจาก autocomplete/brunoVarInfo spec ผ่าน, ค่าลับไม่โผล่ |
| U5 ช่องบรรทัดเดียว | SingleLine, MultiLine, ค่าลับ | `input/` | U1 | กลาง | เทสต์ Enter/Alt+Enter/mask |
| U6 ตาราง + bulk | ตาม 3.4 | `shared/table/` | U5 | ยาก (virtual + ลาก + ปรับกว้าง) | headless 1,000 แถว, bulk ไปกลับไม่เสียข้อมูล |
| U7 โครงแท็บ request | split pane, สลับชนิด, ตัวนับแท็บ | `request_view/` (ชั้นบน), `shared/split/` | โครงหน้าต่าง | กลาง | ลาก/ยุบ/คืนค่าตาม 2.2 มีเทสต์ |
| U8 HTTP pane | URL bar, params, headers, body, multipart, file, settings, วาง cURL | `request_view/http/` | U5, U6, U7 | กลาง (ชิ้นเยอะ) | เปิดไฟล์ตัวอย่าง แก้ บันทึก ส่งได้ |
| U9 auth | 12 โหมด + UI OAuth2 | `request_view/auth/` | U5, U6 | กลาง | ทุกโหมดบันทึกลง `.bru`/`.yml` ครบ ค่าเริ่มตรง 3.3 |
| U10 vars/assert/script | แท็บ Vars, Assert, Script, Tests | `request_view/scripting/` | U1, U6, ตอบคำถาม 1 | กลาง | `.lua` ถูกสร้าง/แก้ ช่อง script เดิมไม่ถูกแตะ |
| U11 โครง response | แท็บ, status, ปุ่ม, headers, tests, การ์ด error, หน้าเตือนใหญ่ | `response/pane/` | U7, สัญญา event | กลาง | ขีดจำกัดตาม 3.5 มีเทสต์ |
| U12 มุมมอง body | รูปแบบ, sniff ชนิด, ต้นไม้ JSON/XML, hex, รูป, JSONPath, charset | `response/body/` | U1, U2 (ตรรกะเริ่มได้ก่อน) | ยาก (ข้อมูลใหญ่ ไม่คัดลอก) | ไฟล์ `response-parsing/` ครบ, 50MB ไม่ค้าง |
| U13 timeline | ตาม 3.6 | `response/timeline/` | U11, ที่เก็บประวัติ | กลาง | เคส buildEntries ผ่าน |
| U14 stream | ข้อความ WS/SSE/gRPC + gRPC response | `response/stream/` | U1, U11 | กลาง | 10,000 ข้อความเลื่อนได้ memory มีเพดาน |
| U15 GraphQL | parser, schema, เติมคำ, variables, query builder, docs explorer | `graphql_view/` | U1, U4, U8 | ยาก (ต้องมี type system) | introspection จาก server ตัวอย่างแล้วเติมคำ/validate ได้ |
| U16 gRPC + WS pane | ฝั่ง request | `grpc_view/`, `ws_view/` | U1, U6, ชั้น gRPC/WS | กลาง | ครบ 4 แบบการเรียก gRPC, WS ต่อ/ส่ง/ตัด |
| U17 example | ดู/แก้/บันทึก/Try | `example/` | U6, U12, ตัวเขียนไฟล์ | กลาง | ไฟล์ที่มี example เปิด-บันทึกเหมือนเดิม |
| U18 runner UI | ตาม 2.3 | `runner_view/` | runner engine, U11 | กลาง | รัน collection ตัวอย่าง กรอง/ยกเลิกได้ |
| U19 docs | วาด Markdown + แก้ (ขอบเขตตามคำถาม 2) | `docs_view/` | U1 | กลาง (แบบดิบ) / ยาก (WYSIWYG) | GFM ตาราง/task/code แสดงถูก |
| U20 generate code | ตรรกะ + dialog | `codegen/` | interpolation, auth (dialog รอ U1) | กลาง (ปริมาณมาก escape ละเอียด) | output เทียบต้นแบบตาม fixture ทุก client |
| U21 AI | client, popover, chat, diff, ghost text | `ai/` | U1, preferences, ที่เก็บ key | ยาก (streaming + tool loop) | เทสต์กับ provider จำลอง, ไม่ส่งค่าจริง/ค่าลับ |

ทุกชิ้น: `blood check`, `blood lint`, `blood test` ของไฟล์ตัวเองผ่าน และมี agent อื่นรีวิวเทียบตารางข้อ 2

## 6. คำถามถึง user

1. **Assert และ Vars post-response ใช้ JavaScript expression (เช่น `res.body.items[0].id`)** ทำอย่างไร
   ก) เขียนตัวอ่าน path ที่รองรับส่วนที่ใช้บ่อย (จุด, `[0]` นับจาก 0, ค่าคงที่) เกินนั้นขึ้นว่าไม่รองรับ (แนะนำ: collection เดิมส่วนใหญ่ใช้ต่อได้โดยไม่แก้ไฟล์) ข) ตีความเป็น Lua (array นับจาก 1 ของเดิมพังเงียบ) ค) ใช้ Lua เฉพาะที่ผู้ใช้เขียนใหม่ พร้อมเครื่องหมายแยก
2. **Docs** ก) แก้ Markdown ดิบ + ดูผลข้าง ๆ (แนะนำให้ทำก่อน) ข) WYSIWYG เหมือนต้นแบบ (ชิ้นใหญ่เพิ่มอีกชิ้น) ค) ก) ก่อน แล้ว ข) ภายหลัง · raw HTML ในเอกสารจะแสดงเป็นข้อความ ยอมรับไหม
3. **HTML / PDF / เสียง / วิดีโอ** ก) ปุ่ม "เปิดด้วยโปรแกรมเครื่อง" พร้อมถามยืนยัน (แนะนำ; หมายเหตุ: HTML จาก server จะรันสคริปต์ในเบราว์เซอร์จริง) ข) แสดงโค้ด/hex อย่างเดียว
4. **แท็บ App และไฟล์ชนิด app** ก) เปิดแก้โค้ดได้ ไม่มี preview และบอกเหตุผล (แนะนำ) ข) ซ่อน
5. **Generate code** ก) ครบ 40 ตัวเลือก โดยส่ง curl, fetch, python ก่อน (แนะนำ ตาม "ทำทั้งแอป") ข) เฉพาะชุดที่ user ใช้จริง
6. **charset เก่า** ก) เขียนตัวถอด TIS-620/Windows-874 และ latin1 (แนะนำ) ข) รองรับแค่ UTF-8/UTF-16
7. **ถ้า U0 พบว่า IME/ภาษาไทยใน widget ที่วาดเองใช้ไม่ได้** ก) หยุดแล้วรายงาน user (แนะนำ) ข) ใช้ `ui.editor` ไม่มีสีชั่วคราวและทำชิ้นอื่นต่อ

## ยังไม่ได้ตรวจ

- พฤติกรรมจริงของ Blood ทุกข้อ: ดูจาก `blood guide`, `pkg.sig`, `std.sig` เท่านั้น ไม่ได้เขียน/รันโค้ด (ความเร็ว `measure_text`, การวาดสระ/วรรณยุกต์ไทย, หลายหน้าต่าง, รายละเอียด timing ของ `http`)
- ภายในของ QueryBuilder, `bruno-graphql-docs`, RichTextEditor, SensitiveFieldWarning, FilePickerEditor, layout ละเอียดของ Runner และ Response Example, protocol ของ AI provider, การแปลง cURL
- `C/RequestTabs` (แถบแท็บ), Devtools console, ตาราง environment, VariablesSidebar ถือว่าอยู่ในขอบเขตส่วนอื่น
