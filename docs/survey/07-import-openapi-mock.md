# 07 นำเข้า/ส่งออก, OpenAPI, mock server

สำรวจจาก bruno `820a6da8d` (2026-12-29) แบบอ่านอย่างเดียว ไม่ได้รันเทสต์หรือ build
ตัวย่อ path (ใต้ `packages/`): `C/`=bruno-converters/src · `E/`=bruno-electron/src · `A/`=bruno-app/src · `M/`=bruno-mock-server/src · `F/`=bruno-filestore/src

## 1. สรุป

- ตัวแปลงใน converters 16,465 บรรทัด (เทสต์ 107 ไฟล์ ราว 1,940 เคส) และยังมีตัวแปลงนอก package: curl และ Bruno→OpenAPI อยู่ใน bruno-app
- ส่วนยากสุด 3 อย่าง: แปลงสคริปต์ Postman (ใช้ AST ของ JavaScript), กฎ merge ของ OpenAPI sync, ตัวแปลง OpenAPI/WSDL ที่ผลต้องคงที่
- Blood 0.0.26 มี `zip`, `xml`, `yaml`, `md`, `regex` (มี PCRE), `diff`, `tree_sitter`, `http` server และ gzip/deflate ใน `std.compress` (ดูจาก `blood guide packages`, ยังไม่ได้ลองใช้จริง)
- ที่ Blood ยังไม่มีทางตรง: Swagger UI (ต้อง webview), jscodeshift, faker
- `goals.md` ไม่พูดถึงหลายฟีเจอร์ (ทำเครื่องหมาย `*` ในตาราง)

## 2. รายการฟีเจอร์

ต้องมีก่อน: P1 data model กลาง · P2 อ่าน/เขียน .bru/.yml/bruno.json/opencollection.yml · P3 HTTP client (proxy, cert) · P4 Lua runtime · P5 โครง UI (modal, tab, code editor, diff view) · P6 environment/secret
`*` = `docs/goals.md` ไม่ได้พูดถึงชัด ๆ

| ฟีเจอร์ | พฤติกรรมที่ต้องเหมือนเดิม | ต้นแบบ | ขนาด | ก่อน | Blood ใช้/ขาด |
|---|---|---|---|---|---|
| Postman v2.0/v2.1 → Bruno | schema.getpostman.com และ schema.postman.com, มี envelope `{collection}` ได้, คืน issues + รายงานสคริปต์ | `C/postman/postman-to-bruno.js:1232` | L | P1 | `std.json` |
| Postman v3 (`$kind: collection`) `*` | http/graphql/grpc, phase ชื่อใหม่ | `C/postman/postman-v3-to-bruno.js` | M | P1 | `std.json`, `proto` |
| แปลงสคริปต์ Postman | ดูข้อ 3.1 | `C/postman/postman-translations.js:205`, `C/utils/postman-to-bruno-translator.js:733` | XL | P4, ข้อถาม Q1 | ขาด jscodeshift; มี `tree_sitter` แต่ยังไม่ได้ตรวจว่ามี grammar JS |
| Postman environment → Bruno | secret, enabled ค่าเริ่ม true | `C/postman/postman-env-to-bruno-env.js` | S | P1,P6 | `std.json` |
| Postman package report `*` | แจ้ง npm package ที่สคริปต์ใช้ | `C/postman/postman-package-detector.js`, `A/components/Sidebar/PostmanPackageReport` | M | Q2 | ไม่มีความหมายเมื่อเป็น Lua |
| Bruno → Postman v2.1.0 | ดูข้อ 3.2 | `C/postman/bruno-to-postman.js:156` | L | P1,Q1 | `std.json` |
| Insomnia v4/v5 → Bruno | JSON หรือ YAML | `C/insomnia/insomnia-to-bruno.js` | S | P1 | `std.json`, `yaml` |
| OpenAPI 3.x → Bruno | ดูข้อ 3.3 | `C/openapi/openapi-to-bruno.js:1272`, `openapi-common.js`, `schema-composition.js` | XL | P1,P2,P6 | `yaml`, `std.json`, `md` |
| Swagger 2.0 → Bruno `*` | เรียกจาก openApiToBruno เมื่อ `swagger` ขึ้นต้น 2 | `C/openapi/swagger2-to-bruno.js:721` | L | ตัวบน | เหมือนบน |
| WSDL → Bruno | SOAP envelope, ตาม schema import | `C/wsdl/wsdl-to-bruno.js`, `schema-graph.js`, `E/ipc/wsdl.js` | L | P1,P3 | `xml` (scanner แบบ chunk ต้องสร้าง tree เอง) |
| OpenCollection ไฟล์เดียว ↔ Bruno `*` | `opencollection: 1.0.0` สองทาง | `C/opencollection/*.ts`, `A/utils/importers/opencollection.js`, `A/utils/exporters/opencollection.js` | L | P1,P2 | `yaml` |
| Bruno JSON export เก่า (นำเข้า) `*` | ต้องมี version, name, items | `A/utils/importers/bruno-collection.js` | S | P1 | `std.json` |
| Bruno environment นำเข้า/ส่งออก `*` | 3 รูปแบบ: ไฟล์ละ env, ไฟล์เดียว `info.type: bruno-environment`, object เดียว | `A/utils/importers/bruno-environment.js`, `E/ipc/collection.js:1035` | S | P6 | `std.json` |
| Bruno → OpenAPI `*` | สร้าง spec จาก collection, server จาก baseUrl ของแต่ละ env, ไม่ใส่ค่า secret | `A/utils/exporters/openapi-spec.js:59` (717 บรรทัด, 80 เคส) | L | P1,P6 | `yaml` |
| curl → request `*` | วางใน URL bar หรือ New Request | `A/utils/curl/{parse-curl,curl-to-json,index}.js` | M | P1 | ต้องเขียน shell tokenizer เอง (ของเดิมใช้ `shell-quote`) |
| ตรวจชนิดไฟล์และอ่านแหล่งนำเข้า `*` | ไฟล์, หลายไฟล์, URL, ข้อความวาง, zip | `A/utils/importers/import-sources.js` | M | ตัวแปลง, P3 | `std.json`, `yaml` |
| เขียน collection จากผลนำเข้า | ชื่อโฟลเดอร์/ไฟล์ซ้ำเติมเลข, เลือก bru หรือ yml | `E/ipc/collection.js:1442` | M | P2 | `std` fs |
| หน้าจอนำเข้า (Open/Import modal, เลือกที่เก็บ, ตัวเลือก) | tabs: เครื่อง, Git, รายการล่าสุด, เลือกโฟลเดอร์ | `A/components/OpenCollectionModal`, `A/components/Sidebar/ImportCollectionLocation` | L | P5 | `ui`, `ui.desktop` |
| Bulk import `*` | หลายไฟล์พร้อมกัน ข้ามไฟล์ที่อ่านไม่ได้และรายงานชื่อ | `A/components/Sidebar/BulkImportCollectionLocation` (979) | M | หน้าจอบน | `ui` |
| ส่งออก: Share Collection | ZIP (แนะนำ), YAML ไฟล์เดียว, Postman | `A/components/ShareCollection`, `E/ipc/collection.js:2606,2666,2670` | S | ตัวแปลง, P5 | `zip` |
| Export/Import ZIP collection `*` | ดูข้อ 3.6 | `E/ipc/collection.js:2606-2760` | M | P2 | `zip` |
| Export/Import ZIP workspace `*` | ต้องมี `workspace.yml`, ชื่อซ้ำเติม ` (n)` | `E/ipc/workspace.js:353-533` | M | workspace (ขอบเขตคนอื่น) | `zip` |
| นำเข้าจาก Git URL (clone) `*` | เลือก branch, SSH key, แสดง progress, ล้มแล้วลบโฟลเดอร์ที่สร้าง | `E/ipc/git.js:52`, `E/utils/git.js:747`, `A/components/Sidebar/CloneGitRespository` | M | P5 | เรียก `git` ภายนอกตาม goals |
| OpenAPI sync (engine) | ดูข้อ 3.4 | `E/ipc/openapi-sync.js` (~2,300) | XL | OpenAPI→Bruno, P2, P3 | `diff` |
| อนุมัติแหล่ง spec + auto check `*` | อนุมัติต่อเครื่อง, ทุก 5/15/30/60 นาที (เริ่ม 5) | `E/store/openapi-sync-sources.js`, `E/services/openapi-sync-sources`, `E/ipc/openapi-sync-sources.js`, `A/providers/App/useOpenAPISyncPolling.js` | M | sync | ต้องมีที่เก็บ preference |
| OpenAPI sync (หน้าจอ) | เชื่อม spec, overview, review เลือกทีละ endpoint, diff สองฝั่ง, ตั้งค่า, ตัดการเชื่อม | `A/components/OpenAPISyncTab` (~4,000), `OpenAPISpecTab` | XL | engine, P5 | `ui`, `diff` |
| จัดการไฟล์ API spec ใน workspace `*` | เปิด, สร้าง, ลบออก, เปลี่ยนชื่อ, clone, ลบไฟล์, ดึงจาก URL, สร้าง collection จาก spec และกลับกัน | `E/ipc/apiSpec.js:134-232`, `A/components/Sidebar/ApiSpecs` (~1,500) | L | P2,P5 | `ui` |
| API Spec viewer + Swagger UI `*` | editor ซ้าย, Swagger UI ขวา (มี Try it ผ่าน proxy) | `A/components/ApiSpecPanel`, `A/components/ApiSpecPanel/Renderers/Swagger/index.js:2`, `E/ipc/swagger-fetch.js` | XL | Q3 | ขาด webview |
| Mock server engine | ดูข้อ 3.5 | `M/mock-server.js`, `mock-rule-matcher.js`, `mock-response-routes.js` | M | P1 | `http`, `regex` |
| ไฟล์ mock `mocks/*.yml` `*` | format 2.0.0, ย้าย v1 อัตโนมัติ, ของใหม่กว่าเป็น read-only | `F/formats/yml/mock-server/`, `M/mock-server-store.js` | M | P2 | `yaml` |
| สร้าง mock จาก spec/collection `*` | ดูข้อ 3.5 | `M/mock-spec-routes.js`, `M/mock-example-generator.js` | M | OpenAPI อ่าน | ขาด faker ต้องเขียนเอง |
| หน้าจอ mock server | สร้าง/clone/ลบ/เปลี่ยนชื่อ, ตาราง route, request log, แก้ response และ rules | `A/components/MockServer` (~4,800), `E/ipc/mock-server/` | XL | engine, P5 | `ui` |
| GraphQL docs explorer `*` (goals มีแค่ "schema/docs") | ไล่ดู type/field, ค้น, markdown | `bruno-graphql-docs/src` (~1,340, เทสต์ 1 ไฟล์) | M | introspection (ขอบเขต GraphQL), P5 | `md`, `ui` |
| CLI `import openapi/wsdl/postman` | `--output`/`--output-file`, `--group-by`, `--env`, `--insecure`, URL ≤10MB timeout 30s | `bruno-cli/src/commands/import.js` | M | ตัวแปลง, CLI core | `cli` |

## 3. รายละเอียดที่พลาดง่าย

### 3.1 สคริปต์ Postman → Bruno

ทำอย่างไร (`postman-translations.js:205`, `postman-to-bruno-translator.js:733`):
1. ต่อ array ด้วย `\n` แล้ว parse เป็น AST ด้วย jscodeshift
2. `postman` → `pm`, ไล่ alias (`const r = pm.response`, destructuring) จนนิ่ง และลบประกาศซ้ำ
3. cookie jar: เปลี่ยนชื่อ method บนตัวแปร jar
4. ตาราง 1:1 ราว 130 รายการ (`pm.environment.get`→`bru.getEnvVar`, `pm.test`→`test`, `pm.expect`→`expect`, `pm.response.json`→`res.getBody`, globals, collectionVariables, request, headers, execution)
5. แปลงซับซ้อน: `pm.sendRequest` (config, body mode, callback, promise, async), `environment.has`, `to.have.status/header/body`, `to.be.ok/success/...`, `setNextRequest(null)`→`bru.runner.stopExecution()`, `headers.add/upsert`
6. ของเก่า: `responseBody`, `responseHeaders`, `tests["x"]=expr`
7. เติม `require` ให้ CryptoJS, `_`, moment, cheerio, tv4
8. AST ล้ม → แทนด้วย regex → ล้มอีกคงต้นฉบับ พร้อม issue; นับ `pm.` ที่เหลือใส่รายงาน (`postman-script-report.js`)

- event `prerequest` → `script.req`, event `test` → `script.res` (ไม่ใช่ `tests`)
- `preserveScripts` คงของเดิมไม่แปลง
- ปลายทาง Lua: ดู Q1 ห้ามตัดสินเอง และต้องมีคำตอบเรื่อง `test`/`expect`, `require` library ฝั่ง Lua ก่อน
- ผลข้างเคียงที่เกี่ยวกัน: OpenAPI import สร้างสคริปต์ JS จาก `links` (`bru.setVar('<op>_<param>', res.body.x)`), WSDL/gRPC/อื่นอาจพาสคริปต์มาด้วย

### 3.2 Bruno → Postman

- ตัวแปร collection สร้างจากทุก `{{x}}` ที่พบ (ค่าว่าง) รวม vars req/res; ลบ uid และค่า secret
- โฟลเดอร์เรียงชื่อแล้ว seq, request เรียง seq; ส่งออกเฉพาะ http/graphql (grpc และ ws หายเงียบ)
- `sanitizeUrl` ยุบ `//` และ `\`; auth `inherit` → ไม่ใส่; example ค่าเริ่ม 200/OK; GET/HEAD/OPTIONS มี body ใส่ `disableBodyPruning`
- request transient ถูกกรองก่อนส่งออก (`A/utils/exporters/postman-collection.js`)

### 3.3 นำเข้า: ค่าเริ่มต้นและกรณีขอบ

Postman
- auth root ค่าเริ่ม `none`, โฟลเดอร์/request ค่าเริ่ม `inherit`; `noauth`→`none`; ชนิดไม่รู้จัก→`none`
- oauth2 ไม่มี grant_type = authorization_code, ค่าไม่รู้จัก = client_credentials; oauth1 ค่าเริ่ม HMAC-SHA1, 1.0; edgegrid→`akamai-edgegrid`
- URL ใช้ raw ก่อน ตัด `#fragment`; header เป็น string `K: V\r\n` ได้; ค่าที่เป็น object ถูก stringify
- ชื่อซ้ำเติม `_1`,`_2`; ไม่มี method = issue ระดับ error และข้าม request; seq = index+1
- settings: `encodeUrl = disableUrlEncoding !== true`; ตัวแปรที่มีอักขระต้องห้ามแทนด้วย `_`

OpenAPI (`openapi-to-bruno.js`, `openapi-common.js`)
- option: `groupBy` tags(เริ่ม)|path, `authPlacement`, `requestNameSource` (summary, operationId, description, path), `collectionFormat` (yml คง tag ตามเดิม, bru ผ่าน `sanitizeTag` `C/common/index.js:55`)
- ชื่อ request ตัดที่ 100 ตัวอักษร/200 byte UTF-8 ตาม grapheme (`openapi-common.js:915`)
- `{id}`→`:id`; param ระดับ path รวมกับ operation (ทับด้วย `name:in`); ใช้ security scheme แรก; ค่า auth เป็น `{{username}}`, `{{token}}`, `{{apiKey}}`, `{{oauth_*}}`
- requestBody ใช้ content type แรกเท่านั้น; ลำดับค่า param: example, examples, schema.default, schema example
- `$ref` รองรับ `#/components/` เท่าที่อ่าน มี placeholder กันวน; external ref ยังไม่ได้ตรวจ (มี fixture `openapi-multifile.yaml`)
- environment จาก `servers` (ชื่อซ้ำเติม ` (n)`), ตัวแปร server `{x}`→`{{x}}`; มี `x-bruno-variants`
- ขีดจำกัด schema-composition: `FLATTEN_REBUILD_LIMIT 2000`, `EXAMPLE_VALUE_LIMIT 5000`, depth `[32,6,4,3,2,1]`

Insomnia: auth แค่ basic/bearer; `{{ _.var }}`→`{{var}}`; ชื่อซ้ำ `_N`; env ซ้อนแบนเป็นคีย์จุด sub-env ทับ base แบบตื้น; ไม่มีสคริปต์

WSDL: ต้องคงลำดับ element (ของเดิมประทับ `#position`); SOAPAction จาก binding ไม่มีใช้ `"targetNamespace+opName"`; import schema สูงสุด 64 เอกสาร; อ่านไฟล์ได้เฉพาะ `.xsd/.wsdl` host เดิม ≤10MB (`E/ipc/wsdl.js`); เห็นเฉพาะ namespace SOAP 1.1 ส่วน SOAP 1.2 ยังไม่ได้ตรวจ

ตรวจชนิดไฟล์ (`import-sources.js`): ลำดับ openapi → wsdl → postman → insomnia → opencollection → bruno; ไฟล์ workspace ต้องแจ้งข้อความเฉพาะ; zip ปนไฟล์อื่นหรือหลาย zip = error; OpenCollection ที่ `bundled: false` ไม่รับ; YAML อ่านด้วย JSON_SCHEMA (วันที่ต้องยังเป็น string)

curl: flag ที่รู้จักมีแค่ `-A -H -d --data --data-ascii --data-urlencode --data-raw --data-binary --json -u -X -b -F -I --compressed -k --digest --ntlm -G`; ไม่รองรับ `-T`; flag อื่นถูกข้าม; รองรับ `$'...'`, `-XPOST`; URL ไม่มี scheme เติม https ใน parse-curl; `-d` หลายตัวต่อด้วย `&`; `-F` บังคับ POST

### 3.4 OpenAPI sync

ขั้นตอน
1. เฉพาะ OpenAPI 3.x ที่มี `paths` (Swagger 2.0 ปฏิเสธ `openapi-sync.js:172`) หนึ่ง spec ต่อ collection
2. ตั้งค่าใน `brunoConfig.openapi[0]`: sourceUrl (ไฟล์เก็บเป็น path สัมพัทธ์), groupBy, authPlacement, requestNameSource, lastSyncDate, specHash
3. สำเนา spec ที่ sync ล่าสุดเก็บใน userData `specs/` + `metadata.json` เขียนแบบ atomic
4. แหล่ง spec ต้องได้รับอนุมัติต่อเครื่อง (`SOURCE_NOT_APPROVED`, `SOURCE_FILE_NOT_FOUND`)
5. ดึง: เติม `_=<timestamp>`, no-cache, timeout 30s, ใช้ proxy/cert ของ env ที่เลือก
6. `check-openapi-updates` (:1217) เทียบ hash = MD5 ของ `JSON.stringify(spec)` (:68)
7. `compare-openapi-specs` (:1233) แปลง spec เก่าและใหม่เป็น Bruno ด้วย option เดียวกันแล้วเทียบ + unified diff ของ JSON (context ทั้งไฟล์)
8. `get-collection-drift` (:1422) เทียบ collection กับ spec ที่เก็บ: inSync/modified/edited/localOnly/missing, `noStoredSpec`
9. UI จัดกลุ่มแบบ 3 ทาง (`A/components/OpenAPISyncTab/utils.js`): เปลี่ยนเฉพาะในเครื่อง = local; spec เปลี่ยน = update; ทั้งคู่ = conflict; ไม่มี base = update
10. `apply-openapi-sync` (:1721) โหมด `spec-only`, `reset` (ทับ แต่คง script/tests/assertions), `sync`

กฎเทียบ
- id = `METHOD:path`; path ตัด `{{..}}`, scheme+host, query, `{p}`→`:p`, ยุบ `//`, ตัด `/` ท้าย (:259) ชื่อ param ต่างกันถือว่าคนละ endpoint ซ้ำกันตัวหลังชนะ
- เทียบ (:1047): param `name:type`, ชื่อ header (ตรงตัวพิมพ์), body mode, auth mode, ชื่อ form field, โครงคีย์ JSON (array ดูตัวแรก) ไม่เทียบค่า; JSON เสียข้าม
- ลำดับ apply: ลบ removed ก่อน (กันชื่อไฟล์ชน) → ลบ localOnly ที่เลือก (ตรวจ method+path ซ้ำ) → เพิ่ม (มีไฟล์แล้วให้ merge) → modified ที่ไม่ได้เลือก `keep-mine` → reset รายตัว → เก็บ spec + hash
- merge (:915) `preserveValues` ค่าเริ่ม true: ชื่อ/docs ทับเฉพาะเมื่อ spec เปลี่ยนเอง; query ใน URL สร้างใหม่โดยคงรูปที่ผู้ใช้พิมพ์; header จับคู่แบบไม่สนตัวพิมพ์; param จับคู่ค่าเดียวกันก่อนแล้วคีย์เดียวกันที่ enabled; enum ใหม่เป็น disabled; spec กำหนดว่ามี field ใด
- auth mode เดิม: ค่าผู้ใช้ชนะ, ต่าง mode: ใช้ spec
- JSON body (:681): ซ่อน `{{var}}` ด้วย U+E000 ก่อน parse, คงค่าผู้ใช้, ตัดคีย์ที่ spec ไม่ประกาศ, ดู oneOf, parse ไม่ได้คงของเดิม; xml/text/sparql ตาม spec เมื่อผู้ใช้ไม่ได้แก้
- ข้าม `node_modules .git environments mocks` และ folder/collection file; กัน path traversal
- ต้องไม่แตะ `.lua` ผิด: ของเดิมไม่รู้จัก `.lua` ดังนั้นลบ/เปลี่ยนชื่อ request ตอน sync ต้องจัดการไฟล์ `.lua` คู่กันด้วย (ข้อกำหนดใน goals)

### 3.5 Mock server

การรับและจับคู่ (`M/mock-server.js:239-520`, `mock-response-routes.js`)
- ฟัง `127.0.0.1` เท่านั้น, port เริ่ม 4000, หลาย server แยกกัน, ตรวจ port ด้วยการลอง connect 250ms
- path ของ route มาจาก `extractMockRoutePath` (`bruno-common/src/utils/url/index.ts:249`): ตัด `{{x}}` ตัวนำหน้าและ host, ตัด query, `{{p}}` ที่เหลือ→`:p`, ยุบ `//`, ตัด `/` ท้าย
- request: ตัด `/` ท้ายหนึ่งตัว, ไม่ใช้ query เลือก route, method ตัวใหญ่
- ลำดับ: (1) `METHOD path` ตรงตัว (2) แบบมี `:param` จำนวน segment เท่ากัน ส่วนคงที่ตรงตัวพิมพ์ param ผ่าน decodeURIComponent; จัดกลุ่มตามรูป (0=คงที่,1=param) รูปที่เรียงน้อยสุดชนะ (`/users/:id` ชนะ `/:resource/:id`) รูปเดียวกันแข่งรวมกัน
- เลือก response: ตัวแรกที่มี rules และผ่าน → ตัวแรกที่ไม่มี rules → 404 `No matching mock response`
- ไม่มี route → 404 `No mock response found` + `availableRoutes` ≤50; OPTIONS ไม่ตรง → 204; CORS `*`; body ≤10mb, JSON เสียเป็น error
- ตอบ: delay ระดับ server; status <200 → 500; ตัด `transfer-encoding content-length content-encoding connection`; header ค่าว่างข้าม; content-type ค่าเริ่มตาม body type; 204 ไม่มี body; ไม่มี templating
- log ≤500 ส่งเป็นชุดทุก 300ms

Rules (`mock-rule-matcher.js`)
- target: header (คีย์ตัวเล็ก หลายค่าต่อด้วย `, `), query, body (`$.a.b[0]`), path
- operator: equals/eq(เริ่ม) neq/notEquals/not_equals gt gte lt lte in notIn contains notContains length matches/regex notMatches startsWith endsWith between isEmpty isNotEmpty isNull isNotNull isUndefined isDefined isTruthy isFalsy isJson isNumber isString isBoolean isArray
- AND เริ่ม หรือ OR; ไม่มี actual → จริงเฉพาะ isUndefined; literal true/false/null/quoted/number ถูกแปลงชนิด; isTruthy คือ `=== true`; regex แบบ JS ไม่มี flag; ค่าชื่ออ่อนไหวถูก `<redacted>` ใน trace

ไฟล์และการสร้าง
- `<workspace>/mocks/<ชื่อ>.yml`: คีย์เรียง `mockserver, info, config, routes, extensions`; route มี `info, http.request, http.response, match{operation all|any, conditions[source,key,operator,value]}`; route ชนิดไม่รู้จักต้องเก็บ raw เขียนกลับ
- v1 สำรองไป `mocks/.backup/` พร้อม `.gitignore`; major >2 = read-only; ชื่อ server/response ห้ามซ้ำ (ไม่สนตัวพิมพ์)
- จาก spec: ทุก status ที่ระบุ, media เลือก json → text/plain → xml, ตัวอย่าง: example → examples[0] → สร้างจาก schema (ถ้าเลือก) ไม่งั้น `{}`
- generator สุ่มค่า: depth ≤8, array 2 ถึง 5, format date-time/date/email/uuid/uri/password เทียบ byte ไม่ได้

### 3.6 ZIP และการเขียนไฟล์

- ส่งออก: level 9, ข้าม `node_modules` และ `.git`, ไฟล์อื่นรวมทั้งไฟล์ซ่อน (อาจมี `.env` ติดไป ดู Q5) `.lua` ต้องติดไปด้วย
- ตรวจ zip: `bruno.json` หรือ `opencollection.yml` ที่ราก หรือลึกหนึ่งชั้น
- นำเข้า: แตกลง tmp, ปฏิเสธ symlink ที่ชี้ออกนอก, ลบ git metadata, ยุบโฟลเดอร์บนชั้นเดียว, config ต้องมีและไม่เป็น symlink
- นำเข้า collection: โฟลเดอร์ชนเติมชื่อใหม่, ไฟล์ request ชนเติม ` (1)` (ไม่สนตัวพิมพ์), `folder.*` เขียนเมื่อมี `meta.name`, bru เขียน `bruno.json` version `1`, yml เขียน `opencollection: 1.0.0`

## 4. วิธีตรวจว่าเหมือนต้นแบบ

| ส่วน | ของที่มีอยู่ | จำนวน |
|---|---|---|
| ตัวแปลง | `bruno-converters/tests/` (input→output ใน JS) | 107 ไฟล์ ~1,940 เคส; กลุ่มใหญ่: openapi ~580, bruno-to-postman ~290, opencollection ~114 |
| Postman round-trip | `bruno-converters/tests/postman/round-trip/fixtures/*.postman_collection.json` | 13 ไฟล์ |
| curl | `A/utils/curl/*.spec.js` | 72 |
| Bruno→OpenAPI | `A/utils/exporters/openapi-spec.spec.js` | 80 |
| ตรวจแหล่งนำเข้า, env | `A/utils/importers/*.spec.js` | 71 |
| OpenAPI sync | `bruno-electron/tests/ipc/openapi-sync-*.spec.js`, `wsdl.test.js` | 360 + 2 (merge 215) |
| Mock server | `bruno-mock-server/tests/` | 9 ไฟล์ 112 |
| e2e (ใช้เป็นรายการพฤติกรรม + fixtures รันกับแอปใหม่ไม่ได้) | `e2e/tests/{import,export,openapi-sync,mock-server,api-spec,open-collection-modal}` | import 73, open-collection-modal 16, environments import/export 11, mock-server 8, openapi-sync 3, อื่น ๆ ~11 |

(จำนวนเคสนับด้วย grep บรรทัด `it(`/`test(`; `.each` นับ 1)

วิธีที่เสนอ: งานแรกของกลุ่มนี้คือทำ "golden corpus" โดยให้ต้นแบบแปลง fixture ทุกไฟล์เป็น JSON ผลลัพธ์ (ตัด uid) เก็บไว้ใน bruno-blood แล้วเทสต์ Blood เทียบ ต้องรันโค้ด JS จึงต้องขออนุญาต user ว่ารันที่ไหน (Colab) ดู Q8

## 5. ชิ้นงานที่เสนอ

โฟลเดอร์ตาม `<domain>/<part>/` ของ `structure.md` · type กลางของ collection อยู่ที่ขั้น 1 ไม่ใช่ของกลุ่มนี้

| # | ชื่อ | ทำอะไร | โฟลเดอร์ | รอ | ระดับ (เหตุผล) | เสร็จเมื่อ |
|---|---|---|---|---|---|---|
| W0 | golden-corpus | ดึง fixture + ผลลัพธ์จากต้นแบบ | `testdata/convert/` | Q8 | ง่าย | ทุกตัวแปลงมีคู่ input/expected ≥ รายการ fixture ข้อ 4 |
| W1 | convert-common | sanitizeTag, ชื่อซ้ำ, uid, seq, issue/report | `convert/common/` | P1 | ง่าย | เทสต์ sanitizeTag 39 เคสผ่าน |
| W2 | postman-import | v2.x, v3, environment (ไม่รวมสคริปต์ ใช้ interface) | `convert/postman_import/` | W1 | ยาก (สาขา auth/body มาก) | fixture ตรง golden ยกเว้นสคริปต์ |
| W3 | script-translate | pm → Lua ตามคำตอบ Q1 | `convert/postman_script/` | P4, Q1 | ยาก (ไม่มี AST tool สำเร็จ) | รายการ pattern ที่เลือกมีเทสต์; ที่เหลือขึ้นในรายงาน |
| W4 | postman-export | Bruno→Postman | `convert/postman_export/` | W1, Q1 | กลาง | round-trip fixtures ตรง |
| W5 | insomnia-curl | Insomnia v4/v5, curl | `convert/insomnia/`, `convert/curl/` | W1 | ง่าย-กลาง (ขอบเขตชัด) | เคส curl 72 + insomnia ผ่าน |
| W6 | openapi-import | 3.x + composition | `openapi/convert/` | W1 | ยาก (ผลต้องคงที่ sync ใช้ต่อ) | เคส openapi ตรง golden |
| W7 | swagger2-wsdl | สองตัวแปลง | `convert/swagger2/`, `convert/wsdl/` | W6 (ส่วน common) | กลาง-ยาก (ต้องสร้าง XML tree) | เคส swagger2 และ wsdl ผ่าน |
| W8 | openapi-export | Bruno→OpenAPI | `openapi/export/` | W1 | กลาง | 80 เคสผ่าน |
| W9 | opencollection-bundle | ไฟล์เดียวสองทาง, Bruno JSON, env export | `convert/bundle/` | P2 | กลาง (ควรใช้ mapper ร่วมกับ .yml) | 114 เคส + round-trip |
| W10 | import-pipeline | ตรวจชนิด, อ่าน URL/ไฟล์, เขียน collection, ZIP, Git clone | `interchange/source/`, `interchange/archive/` | P2, P3, W1 | กลาง (ความปลอดภัย zip) | เคส import-sources ผ่าน + zip symlink/traversal ถูกปฏิเสธ |
| W11 | sync-engine | compare, drift, merge, apply, approval | `openapi/sync/` | W6, P2, P3 | ยาก (กฎ merge) | 360 เคสแปลงเป็น Blood แล้วผ่าน |
| W12 | mock-engine | server, route, rules, log, ไฟล์ yml, สร้างจาก spec | `mock/engine/`, `mock/store/` | P1, P2 (W6 เฉพาะ spec) | กลาง (กฎชัด เทสต์ครบ) | 112 เคสผ่าน |
| W13 | import-export-ui | Open/Import modal, bulk, share, clone git, package report | `interchange/screen/` | P5, W10 | กลาง | เทสต์ `ui.Scene` ครบ flow ไฟล์/URL/zip/git |
| W14 | sync-ui | หน้าจอ sync + diff | `openapi/sync_screen/` | P5, W11 | ยาก (diff สองฝั่ง) | เทสต์ครบ 3 โหมด apply และ conflict |
| W15 | apispec-ui | รายการ spec, editor, viewer ตาม Q3, CreateApiSpec | `openapi/spec_screen/` | P5, W6, W8, Q3 | กลาง-ยาก | ทำครบรายการ IPC ของ apiSpec |
| W16 | mock-ui | หน้าจอ mock | `mock/screen/` | P5, W12 | กลาง | สร้าง/รัน/แก้/log มีเทสต์จอ |
| W17 | graphql-docs | doc explorer | `graphql/docs/` | P5, GraphQL | ง่าย-กลาง | ไล่ type/field และค้นได้ |

CLI `import` ให้คนทำ CLI เรียก W1-W10 ไม่แยกชิ้นในกลุ่มนี้ · ขนาน: W2, W5, W6, W8, W12 เริ่มพร้อมกันได้หลัง P1

## 6. คำถามถึง user

- Q1 สคริปต์ JS จากการนำเข้า (Postman, OpenAPI links) ทำอย่างไรเมื่อแอปรัน Lua: (ก) แปลงเฉพาะ pattern ที่พบบ่อยเป็น `.lua` ที่เหลือใส่เป็น comment พร้อมรายงาน (ข) ไม่แปลง ใส่ JS เดิมเป็น comment ใน `.lua` (ค) แปลงครบแบบต้นแบบ โดยเขียน JS parser/transform เอง (XL) (ง) เขียน JS ลง field `script` เดิมตามต้นแบบ แล้วผู้ใช้แปลงเอง (ต้องยืนยันด้วยว่าข้อห้าม "ไม่เขียน script เดิม" ครอบ collection ที่เพิ่งนำเข้าหรือไม่) (จ) ใช้ AI ช่วยแปลง · แนะนำ (ก)
  พ่วง: ตอนส่งออก Postman จะส่ง JS เดิมใน .bru, แปลง Lua→JS, หรือไม่ส่งสคริปต์พร้อมเตือน · แนะนำส่ง JS เดิมและเตือนเมื่อมี `.lua`
- Q2 รายงาน npm package ของ Postman: ตัดออก หรือเปลี่ยนเป็น "library ที่ฝั่ง Lua ไม่มี" · แนะนำแบบหลัง รวมในรายงานสคริปต์
- Q3 Swagger UI ไม่มี webview: (ก) viewer native แบบอ่านอย่างเดียว (รายการ operation, schema) (ข) ก + ปุ่มสร้าง request ไปลองในแอป (ค) เปิด browser ภายนอก (ง) ตัดออก · แนะนำ (ข)
- Q4 ต้องการครบทุกรูปแบบนำเข้าไหม (Insomnia, WSDL, Swagger 2.0, Postman v3, bulk, Git URL) หรือเลื่อนบางตัว · แนะนำ Postman+OpenAPI+curl+OpenCollection ก่อน แต่คงทั้งหมดในแผน
- Q5 ZIP ของต้นแบบรวมไฟล์ซ่อนทั้งหมด (เช่น `.env`): ทำเหมือนเดิม หรือกันออก/เตือน · แนะนำเตือน
- Q6 มี Git URL import ซึ่งใช้ `git` ของเครื่อง: ยอมรับว่าต้องติดตั้ง git · แนะนำยอมรับ
- Q7 mock data จากต้นแบบสุ่มด้วย faker: ยอมให้ค่าต่างได้ (ตรงแค่ชนิด/format) · แนะนำยอม
- Q8 ขอรันโค้ด JS ของต้นแบบบน Colab เพื่อสร้าง golden output ได้ไหม · แนะนำได้

## ความเสี่ยงและสิ่งที่ยังไม่ได้ตรวจ

ความเสี่ยง
- specHash คือ MD5 ของ `JSON.stringify` ถ้า serialize ต่าง (ลำดับคีย์, ตัวเลข) collection เดิมจะขึ้นว่า spec เปลี่ยน
- sync เทียบ "spec ที่แปลงแล้ว" กับไฟล์ของผู้ใช้ ถ้าตัวแปลง Blood ต่างจากต้นแบบ จะเกิด drift ปลอม
- collection เดิมที่ sync แล้วมีสำเนา spec และการอนุมัติอยู่ใน userData ของ Electron แอปใหม่ต้องตัดสินใจว่าอ่านต่อหรือเริ่มใหม่ (ไม่มี base = ทุกความต่างเป็น spec update)
- YAML/`xml` ของ Blood เป็นของใหม่ พฤติกรรมต่างจาก js-yaml/xml2js ได้

ยังไม่ได้ตรวจ
- API จริงของ `zip/yaml/xml/md/diff/regex` ของ Blood, MD5 ใน `std`, grammar JavaScript ของ `tree_sitter`
- `E/utils/openapi-schema.js`, `E/services/openapi-sync-sources/`, `E/ipc/mock-server/spec-source.js`, `migrateV1ToV2`, `E/services/collection-search/importable-files.js`, ส่วนท้ายของ `import-collection-zip`, `app/apiSpecs.js` + watcher
- เนื้อหา component ใน `MockServer`, `ApiSpecs`, `OpenCollectionModal`, `graphql-docs` (ดูแค่ชื่อไฟล์และขนาด)
- ไม่ได้อ่านเนื้อเทสต์ส่วนใหญ่ และไม่ได้รันเทสต์ใด
