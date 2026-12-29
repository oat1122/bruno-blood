# 03 — สคริปต์, เทสต์, assertion, runner, CLI

ต้นแบบ `/Volumes/SSD1TB/program-files/ME/bruno` @ `820a6da8d` (พาธข้างล่างนับจาก `packages/`)
ย่อ: `J`=`bruno-js/src` · `C`=`bruno-cli/src` · `E`=`bruno-electron/src` · ✔ ทำตรง ๆ · ◐ เปลี่ยนรูป · ✖ ทำไม่ได้/ไม่ควรทำ

## 1. สรุป
- API สคริปต์ของ Bruno ทำใน Lua ได้เกือบหมด โดยให้ host function ทำงานแบบ blocking (ไม่ต้องมี coroutine) และมี prelude ภาษา Lua สร้างตาราง `bru`/`req`/`res`
- เสี่ยงสุด 1: error ตอนรันของ package `lua` 0.0.26 **ไม่มีเลขบรรทัด** ส่วน Bruno ชี้บรรทัดที่พัง
- เสี่ยงสุด 2: chai แบบ property (`to.be.true`, `to.exist`) **เป็น syntax error ใน Lua** ต้องเปลี่ยนเป็นการเรียก และชื่อที่ชนคำสงวนต้องเปลี่ยน
- เสี่ยงสุด 3: host layer ต้องยิง HTTP และสร้าง Vm ซ้อนได้ ยังไม่ได้พิสูจน์ ต้องทำ spike ก่อนทุกงาน
- HTML report และ `docs generate` ของเดิมโหลด JavaScript จาก CDN ใช้ซ้ำไม่ได้ภายใต้กติกา "ไม่มี JavaScript"
- assert / `vars:post-response` ใน `.bru` เป็น expression ของ JS ต้องมีตัวประเมินของเราเอง

## 2. ฟีเจอร์

| ฟีเจอร์ | พฤติกรรมที่ต้องเหมือนเดิม | ต้นแบบ | ขนาด | ต้องมีก่อน | Blood ใช้/ขาด |
|---|---|---|---|---|---|
| ตัวรัน Lua ต่อ phase | แยก scope ต่อระดับ, ยกเลิกได้, จำกัดทรัพยากร | `J/runtime/script-runtime.js` | L | spike | `lua`; ขาดเลขบรรทัด, coroutine |
| แปลงค่า JSON↔Lua | null, array/object ว่าง, เลขใหญ่, byte ดิบ | `J/sandbox/quickjs/utils/index.js:147` | M | ตัวรัน | `std.json`; ค่า dynamic ยังไม่ได้ตรวจ |
| `bru` API | ตาราง 3.1 | `J/bru.js:126` | XL | ตัวรัน, ตัวแปร, HTTP, cookie | ต้องเขียน |
| `req`/`res`/query `res('..a')` | ตาราง 3.2–3.3 | `J/bruno-request.js`, `J/bruno-response.js`, `bruno-query/src/index.ts` | L | แปลงค่า | ต้องเขียน |
| `test`/`expect`/`assert` (chai) | ข้อ 3.4 | `J/test.js`, `J/utils/results.js`, `J/runtime/assert-runtime.js:14-233` | L | ตัวรัน | ต้องเขียน; `regex` |
| JSON Schema Draft-07 (`jsonSchema`) | allErrors + format, ปฏิเสธ `$schema` อื่น | `J/runtime/assert-runtime.js:35-70` | L | แปลงค่า | ไม่เจอ package |
| ไลบรารีใน sandbox (ตาราง 3.5) | ใช้ jwt, crypto, uuid ฯลฯ ได้ | `J/sandbox/quickjs/shims/lib` | L | ตัวรัน | `std.crypto`, `jwt` (early), `xml` |
| โค้ด Lua ใช้ร่วม (`require` ไฟล์ใน collection) | ห้ามออกนอก collection | `J/sandbox/quickjs/index.js` | M | ตัวรัน | `lua` ไม่มี `require`/`load` |
| Assertion 28 ตัว | ข้อ 3.6 | `J/runtime/assert-runtime.js:235-590` | M | ตัวประเมิน path | ต้องเขียน |
| `vars:post-response` | ค่าเป็น expression → `setVar` | `J/runtime/vars-runtime.js` | S | ตัวประเมิน path | ต้องเขียน |
| รวมลำดับสคริปต์ 3 ระดับ | ข้อ 3.7 | `E/utils/collection.js:296`, `C/utils/collection.js:312` | M | ตัวรัน | - |
| แสดง error + console | ข้อ 3.9 | `J/utils/error-formatter.js`, `E/ipc/network/index.js:539-580` | M | ตัวรัน | ขาดเลขบรรทัด |
| Request pipeline ตอนมีสคริปต์ | ข้อ 3.7 | `E/ipc/network/index.js:645,1228`, `C/runner/run-single-request.js` | L | HTTP (โดเมนอื่น) | `http` |
| gRPC hooks 4 ช่วง + `bru.grpc` | ข้อ 3.10 | `E/ipc/network/grpc-script-orchestration.js`, `J/grpc/` | L | gRPC (โดเมนอื่น) | `grpc` |
| รันทั้ง collection/โฟลเดอร์ (ตรรกะ) | ข้อ 3.8 | `E/ipc/network/index.js:1599-2390`, `C/commands/run.js:870-1000` | L | pipeline | concurrency/ยกเลิก |
| หน้าจอ Runner (เลือก/เรียง request, delay, tags, filter All/Passed/Failed/Skipped, Cancel, Run Again, Reset, ดู response) | เหมือนเดิม | `bruno-app/src/components/RunnerResults/` (~1,760 บรรทัด) | L | runner, UI หลัก | `ui`, `ui.kit` |
| CLI `bru run` | ข้อ 3.11 | `C/commands/run.js` | L | runner | `cli`, `std.os.args` |
| Reporter JSON / JUnit / HTML + ตารางสรุป | ข้อ 3.12 | `C/reporters/`, `bruno-common/src/runner/` | M | runner | `std.json`, `xml` (ตัวเขียน XML ยังไม่ได้ตรวจ) |
| CLI เขียนตัวแปรกลับไฟล์ | ข้อ 3.13 | `C/utils/persist-variables.js` (516) | M | ตัวอ่าน/เขียนไฟล์ | - |
| CLI `bru import openapi/wsdl/postman` | options ข้อ 3.14 | `C/commands/import.js` | M (ไม่รวมตัวแปลง) | converters (โดเมนอื่น) | `cli`, `http` |
| CLI `bru docs generate` | options ข้อ 3.14 | `C/commands/docs/generate.js`, `bruno-common/src/api-docs/` | L | ตัวอ่านไฟล์ | `md`; renderer เดิมเป็น JS |

**goals.md ยังไม่ได้พูดถึง:** `require` โมดูลในและ npm, ไลบรารีใน sandbox, `jsonSchema`, `vars:post-response` ที่เป็น JS, `bru.sendRequest`/`runRequest`/cookie jar, `onFail`, safe/developer mode (`securityConfig.jsSandboxMode`, `E/utils/collection.js:999`), `--tests-only` บน `.lua`, การแปลง `pm.*` ตอน import Postman, การเขียนตัวแปรกลับไฟล์จาก CLI, เลขบรรทัดใน error, `bru.visualize` (มีแต่ใน shim ไม่มี method จริง `J/sandbox/quickjs/shims/bru.js:195-204` เช่นเดียวกับ `getSecretVar` ไม่ต้องทำ)

## 3. รายละเอียดที่พลาดง่าย

### 3.1 `bru` (เรียกด้วยจุด `bru.x()` ไม่ใช่ `:`)
ชื่อตัวแปรต้องตรง `^[\w-.]*$` ไม่งั้น throw (`J/bru.js:8-13`); `set*Var` ที่ key ว่าง throw; อ่านค่าแล้ว interpolate `{{}}` ให้

| ฟังก์ชัน → ค่าคืน (บรรทัด `J/bru.js`) | Lua |
|---|---|
| `hasEnvVar(k)`→bool · `getEnvVar(k)` · `setEnvVar(k,v)` · `deleteEnvVar(k)` (ไม่ลบ `__name__`) · `getAllEnvVars()`→table (ไม่ interpolate, ตัด `__name__`) · `deleteAllEnvVars()` (481-570) | ✔ |
| `hasGlobalEnvVar(k)` · `getGlobalEnvVar(k)` · `setGlobalEnvVar(k,v)` · `deleteGlobalEnvVar(k)` · `getAllGlobalEnvVars()` · `deleteAllGlobalEnvVars()` (571-660) | ✔ |
| `hasVar(k)` · `setVar(k,v)` · `getVar(k)` (ตรวจชื่อ) · `deleteVar(k)` · `deleteAllVars()` · `getAllVars()` (700-784) = runtime vars | ✔ |
| `getCollectionVar(k)` · `setCollectionVar(k,v)` · `hasCollectionVar(k)` · `deleteCollectionVar(k)` · `deleteAllCollectionVars()` · `getAllCollectionVars()` (785-861) | ✔ |
| `getFolderVar(k)` · `getRequestVar(k)` (862-883) | ✔ |
| `getEnvName()` · `getGlobalEnvName()` · `getProcessEnv(k)` (ไม่ interpolate) · `getCollectionName()` · `cwd()` (426-480, 906) | ✔ |
| `getOauth2CredentialVar("$oauth2.<id>.<field>")` · `resetOauth2Credential(id)` (id ว่าง throw, ลบ var ทันที) (660-699) | ✔ |
| `interpolate(str or table)`→ชนิดเดิม ลำดับทับ global<collection<env<folder<request<oauth2<runtime<prompt + `process.env` (387) | ✔ (table ต้องผ่าน JSON) |
| `isSafeMode()`→bool (915) | ◐ มี sandbox เดียว ต้องตัดสินว่าคืนอะไร |
| `sleep(ms)` (897) · `setNextRequest(name or nil)` (884) · `runner.setNextRequest` · `runner.skipRequest()` · `runner.stopExecution()` (266-281) | ✔ sleep = host blocking ต้องยกเลิกได้; `nil` ต่างจาก "ไม่ได้เรียก" |
| `utils.minifyJson(str or table)`→str · `utils.minifyXml(str)`→str (289; เฉพาะ developer mode) | ✔ |
| `sendRequest(url or opts, cb?)`→`{status,statusText,headers,data}`; มี cb → `cb(err,res)` (err.status=HTTP status) แล้วไม่ throw; ไม่มี cb แล้วพัง → throw (218; `bruno-requests/src/scripting/send-request.ts`) | ◐ host blocking คืนค่า; prelude เรียก cb ให้ |
| `runRequest(path)`→`{status(เลขหรือ "skipped"),statusText,headers,data,duration,size}` path นับจากราก เติมนามสกุลให้; ws/grpc → skipped; path หาไม่เจอ throw `bru.runRequest: invalid request path - X` (`J/runtime/scripted-entries.js:4`, `E/ipc/network/index.js:836`) | ◐ รัน pipeline ซ้อนด้วย Vm ใหม่; แชร์ env/runtime; ต้องกำหนดเพดานความลึก (ของเดิมไม่เห็นเพดาน ยังไม่ได้ตรวจละเอียด) |
| `getTestResults()`/`getAssertionResults()`→`{summary={total,passed,failed,skipped}, results={...}}` (`J/sandbox/quickjs/shims/bru.js`) assertion รันหลัง post-response จึงเห็นได้ครั้งแรกใน tests | ✔ |
| `cookies.` (cookie ของ URL request ปัจจุบัน): `get/one(name)`, `has(name,v?)`, `all()`, `idx(i)`, `count()`, `indexOf`, `find/filter/each/map/reduce(fn)`, `toObject()`, `toString()`, `toJSON()`, `add/upsert(obj,cb?)`, `remove/delete(name,cb?)`, `clear(cb?)` (238; `J/cookie-list.js`, `J/readonly-property-list.js`) | ◐ เขียนแบบ sync, cb เรียกทันที |
| `cookies.jar()` → `getCookie(url,name,cb?)`, `getCookies(url,cb?)`, `setCookie(url,nameOrObj,value?,cb?)`, `setCookies(url,arr,cb?)`, `hasCookie(url,name,cb?)`, `deleteCookie(url,name,cb?)`, `deleteCookies(url,cb?)`, `clear(cb?)` URL ถูก interpolate; ข้อความ error ใน `bruno-requests/src/cookies/index.ts` | ◐ เหมือนบน |
| `visualize` | ✖ |

### 3.2 `req` (`J/bruno-request.js`)
- property: `url, method, headers, timeout, name, pathParams, tags, headerList, body` (body ถูก parse เฉพาะ JSON content type) — ✔ แต่ต้องซิงก์กับ host: แก้ผ่าน setter แล้ว property ต้องเปลี่ยนตาม (ใช้ `__index`)
- ✔ `getUrl() setUrl(u) getHost() getPath()` (แทน `:param` ที่ enabled และไม่ว่าง, :146) `getQueryString() getMethod() setMethod(m) getName() getTags() getPathParams()`→`{{name,value,type}}`
- ✔ `getAuthMode()`→`oauth2|oauth1|bearer|basic|apikey|awsv4|digest|wsse|none` (:206) · `getExecutionMode()`→`standalone|runner|cli`
- ✔ `getHeaders() setHeaders(t)` (แทนทั้งชุด) `deleteHeaders(arr) getHeader(n) setHeader(n,v) deleteHeader(n)` — **case-sensitive**; `setHeader` ตัวพิมพ์ต่างจะเก็บคู่กัน; `deleteHeader` จำไว้เพื่อไม่ให้เติม default header กลับ (:305-320)
- ◐ `getBody({raw=true}) setBody(data,{raw=true})` table → JSON เมื่อ JSON content type (ต้องแยก array/object, null) · `setMaxRedirects(n) getTimeout() setTimeout(ms) disableParsingResponseJson()` ✔
- ◐ `onFail(fn)` (:418, developer mode เท่านั้น): เรียกเมื่อ network error; host เรียก Lua ซ้อนไม่ได้ ให้ prelude เก็บ fn ใน global แล้ว host `Vm.call` หลังส่งพลาด (ต้องเก็บ Vm ไว้); handler พัง → ข้อความ "1. Request failed: … 2. Error executing onFail handler: …" (`E/ipc/network/index.js:2467`)
- `headerList`: อ่าน `get/one/all/idx/count/indexOf/has/find/filter/each/map/reduce/toObject(excludeDisabled,caseSensitive,multiValue,sanitizeKeys)/toString/toJSON` เขียน `add(item or "K: v" or name,value) upsert(...)→true ถ้าเพิ่มใหม่ remove(fn|name|item) clear() populate() repopulate() assimilate(src,prune)` **case-insensitive** (`J/header-list.js`) ✔

### 3.3 `res` (`J/bruno-response.js`)
- property: `status, statusText, headers (key ตัวเล็ก), body, responseTime, url, headerList (อ่านอย่างเดียว; เขียน → error "HeaderList is read-only…")`
- ✔ `getStatus() getStatusText() getHeader(n)` (ไม่สน case, :111) `getHeaders() getBody() getResponseTime() getUrl() getSize()`→`{header,body,total}` (header คิดเป็นบรรทัด HTTP/1.1)
- ◐ `setBody(data)` (:165) เปลี่ยน dataBuffer ด้วย; safe mode ของเดิม `res.body` ยังเป็นค่าเก่า ใน developer mode เป็นค่าใหม่ (เลือกแบบใหม่) · `getDataBuffer()` → Lua string ✔
- ✔ `res("a.b[0]..c[?]", fn...)` (`bruno-query/src/index.ts`): `..` ค้นลึก, `[?]` กรอง/แมปด้วย fn หรือ object, array ถูก flatten ลึกและตัด null, ว่าง→undefined, fn ขาด → error `missing function for …`, **index 0-based** ใช้ `__call`

### 3.4 `test` / `expect`
- `test(desc, fn)` ไม่ throw ออกมา: pass → `{status="pass"}`; assertion พัง → `{status="fail",error,actual,expected}`; error อื่น → `{error=message or "An unexpected error occurred."}` เขียนใน prelude ด้วย `pcall` (`ErrorKind.Limit` จับไม่ได้)
- ใช้จริงในตัวอย่าง (489 ไฟล์มีสคริปต์, `test(` 1,076, `expect` 2,061): `to.equal` 1205, `to.eql` 88, `to.deep.equal` 88, `be.a` 86, `include` 58, `be.true` 50, `be.an` 46, `contain` 46, `have.jsonSchema` 41, `be.undefined` 41, `have.property` 36, `be.at.least` 29, `not.have.jsonSchema` 26, `be.false` 23, `have.jsonBody` 22, `match` 21, `be.null` 20, `not.equal` 12, `not.be.undefined` 10, `exist` 10, ≤8: `instanceOf, greaterThan, not.have.property, lessThan, lengthOf, throw, above, below, most, empty, json` · `assert.*` 0 ครั้ง
- เพิ่มเอง: `jsonBody()` 0 arg = เป็น object/array; object = deep equal; string = มี path (dot/bracket/quoted); 2 arg = path เท่าค่า (`J/runtime/assert-runtime.js:92-233`) · `match` กับ undefined = false · plugin chai-string (`startWith`, `endWith`)
- **ไวยากรณ์ Lua 5.1**: `expect(x).to.be.true` ผิด 2 ชั้น (`true` เป็นคำสงวน และ statement ที่เป็นแค่ field access ไม่ได้) `to.not.equal` ก็ผิด → terminator ต้องเป็นการเรียก และต้องมีชื่อแทน `not/and/true/false/nil` (คำถามข้อ 1)
- `be.a("array")`: Lua แยก array/object/table ว่างไม่ได้เอง ต้องติด marker ตอนแปลง JSON

### 3.5 ไลบรารีที่สคริปต์เดิมใช้ (นับ `require` ในตัวอย่าง: น้อย)
safe mode มี: chai, moment, buffer, btoa, atob, crypto-js, tv4, ajv(+formats), nanoid, axios, uuid, path, jsonwebtoken, โมดูล `.js` ใน collection (error `Access to files outside of the collectionPath is not allowed.` / `Cannot find module X`); developer mode เพิ่ม npm, fs, fetch, timers ฯลฯ (`J/sandbox/node-vm/constants.js`)
พบในตัวอย่าง: jsonwebtoken 8, fs 5, xml2js 3, cheerio 3, ajv 2, btoa 2, และอย่างละ ≤1–2: nanoid, crypto-js, tv4, uuid, axios, jose, faker, atob · `moment` 0 ครั้ง
ใน Lua: npm ✖ · `axios` → `bru.sendRequest` ◐ · base64/uuid/nanoid/hash/HMAC/jwt ◐ เป็น host function · xml ◐ · cheerio/moment/faker ✖ ในรอบแรก
`setTimeout` (ใช้ใน 19 บล็อก), `await` 165, `Promise` 37 → ใน Lua ตัด `await` ทิ้ง ใช้ `bru.sleep`

### 3.6 Assertion (28 ตัว, `J/runtime/assert-runtime.js:235-590`)
- แยกด้วย `trim().split(" ")` คำแรกเป็น operator; ไม่รู้จักหรือว่าง → `eq` ทั้งสตริง; unary 12 ตัวทิ้งค่าด้านขวา; รันเฉพาะ enabled (`~` = ปิด)
- เทียบ: `eq`(strict ===) `neq` `gt` `gte` `lt` `lte` `in` `notIn` (ตัด `[ ]` แล้ว split `,`) `contains` `notContains` (chai include: สตริง/อาร์เรย์/บางส่วนของ object) `length` `matches` `notMatches` (ตัด `/ /` ครอบ ไม่มี flag, regex ของ JS) `startsWith` `endsWith` `between` (`a,b` รวมปลาย)
- unary: `isEmpty` `isNotEmpty` `isNull` `isUndefined` `isDefined` `isTruthy` (**ต้องเป็น `true` แท้**) `isFalsy` (**`false` แท้**) `isJson` (array หรือ plain object) `isNumber` `isString` `isBoolean` `isArray`
- ค่าด้านขวา: แทน `{{}}` แล้ว `true/false/null/undefined` → ชนิดจริง, ครอบ quote → สตริง, ตัวเลข → number (เกิน `MAX_SAFE_INTEGER` คงเป็นสตริง), อื่น ๆ ประเมินเป็น template literal จึงใช้ `${...}` ได้ (`J/utils.js:65-108`)
- ด้านซ้าย: expression JS ใดก็ได้ มี context = ตัวแปรทุกชั้น + `bru, req, res`; `res` ในนี้มีแค่ `status,statusText,headers,body,responseTime,url,jq(),res(q)` ไม่มี `getStatus()` (`J/utils.js:110-128`)
- ใช้จริง 407 บรรทัด/175 ไฟล์: eq 362, implicit 19, isNumber 10, contains 7, matches 2, อื่น ≤1; ด้านซ้าย `res.body…` 243, `res.status` 145, `req.…` 15 เกือบทั้งหมดเป็น path ล้วน (ยกเว้นเช่น `.toString()`)
- `.yml`: `assertions: [{expression, operator, value}]` (`bruno-filestore/src/formats/yml/common/assertions.ts`)
- ผลลัพธ์: `{uid,lhsExpr,rhsExpr,rhsOperand,operator,status,error}` ข้อความ error ของ chai ไปโผล่ในรายงาน ต้องตัดสินว่าต้องเหมือนตัวอักษรแค่ไหน

### 3.7 ลำดับการทำงานต่อ request
1. vars → `pre_request` (collection→โฟลเดอร์นอก→ใน→request) 2. interpolate 3. parse GraphQL variables (`Failed to parse GraphQL variables: …`), เติม `http://` ถ้าไม่มี scheme, encodeUrl ตาม setting 4. ส่ง 5. `vars:post-response` 6. `post_response` 7. assertions 8. `tests`
- `scripts.flow` default `sandwich` (`E/ipc/network/prepare-request.js:395`, `C/runner/prepare-request.js:22`): post/tests = request→โฟลเดอร์ย้อน→collection; `sequential` = ลำดับเดียวกับ pre; gRPC hooks ระดับ request เท่านั้น
- ของเดิมต่อทุกระดับเป็นสคริปต์เดียว (แต่ละท่อนมี scope แยก `:169,:239`): **error ที่ไม่ถูกจับหยุดท่อนที่เหลือทั้งหมด**; `return` จบแค่ท่อนตัวเอง → ใน Lua: 1 Vm ต่อ 1 ไฟล์ต่อ phase, state อยู่ฝั่ง host, พังแล้วหยุดระดับถัดไป ต้องกำหนดว่าโค้ดระดับบนสุดของ `.lua` รันทุก phase
- ตัวแปร runtime/env, ผล `test()` ที่ผ่านแล้ว, `setNextRequest`, `stopExecution` **ยังมีผลแม้สคริปต์พังกลางทาง** (`partialResults`); phase หลังทับ nextRequest ของ phase ก่อน
- `vars:post-response` พังหลายตัวรวมเป็น `N error(s) in post response variables:` แล้วทำงานต่อ
- SSE: post scripts รันตอน stream ปิด · network error: `onFail` แล้วคืน error; ยกเลิก → `REQUEST_CANCELLED` (`E/ipc/network/index.js:1169`)

### 3.8 Runner
- recursive: เรียงโฟลเดอร์แล้วไล่ลึก; ไม่ recursive: `sortByNameThenSequence` (ชื่อก่อน แล้วแทรกตาม `seq`≥1 ลงตำแหน่ง `seq-1`; `bruno-common/src/collection/index.ts:6`) ข้าม transient; กรอง tags (รวม tag โฟลเดอร์); `selectedRequestUids` กำหนดลำดับเอง
- **CLI เรียงไม่เหมือนแอป**: request เรียง `a.seq-b.seq` เฉย ๆ, โฟลเดอร์มาก่อน, ข้าม `environments/`, `mocks/`, `.git`, `node_modules`, `ignore` (`C/utils/collection.js:41-100`)
- gRPC ข้าม (`gRPC requests are skipped in folder/collection runs`); มี prompt variable → skipped; `delay` ไม่ใช้ก่อนตัวแรกและยกเลิกได้
- `skipRequest` → ไม่ส่ง ไม่รัน post; `stopExecution` → จบ (แอป: `collection run was terminated!`; CLI: ที่เหลือเป็น skipped `skipReason="stopExecution"`)
- `setNextRequest`: หาด้วย **ชื่อ** ตัวแรกที่ตรง; `nil` = จบ; ไม่เจอ → log `Could not find request with name 'X'` แล้วไปตัวถัดไป; กระโดด >10000 → `Too many jumps, possible infinite loop` (CLI exit 3)
- pre-request error → request นั้น status `error` ไม่ส่ง แล้วไปต่อ; post/tests error → เพิ่มผล fail ปลอม `isScriptError=true` ชื่อ `Test Script Error` / `Post-Response Script Error` / `Pre-Request Script Error` (`E/ipc/network/index.js:557`; CLI ไม่เพิ่มของ pre-request)

### 3.9 การแสดง error และ console
- แอป: event `{errorMessage, errorContext={errorType, filePath, errorLine, lines[±3], stack}}`; CLI: `File: … / > N | บรรทัดพัง` (±5 บรรทัด) พร้อมชื่อชนิด error (`J/utils/error-formatter.js`)
- `console.log/debug/info/warn/error` (888 ครั้งในตัวอย่าง): Lua มีแค่ `print` ผ่าน `Host.print` ต้องทำ `console.*` ใน prelude ส่ง level; table ต้อง serialize เอง
- **lua 0.0.26**: syntax error มีบรรทัด `[string]:N:`; runtime error **ไม่มีบรรทัด/traceback**, `error()` ไม่เติม prefix, `compile` ไม่รับชื่อ chunk, ข้อความถูกตัดที่ 128–4096 byte (README + ซอร์ส `pkg/lua/{vm,parser}.blood` จาก github.com/anomalyco/blood tag v0.0.26 อ่านผ่านตัวสรุป ยังไม่ได้รันยืนยัน)
- limit default: 10M steps, depth 200, 262,144 tables, 64 MiB → response JSON ใหญ่อาจชน `Limit` (จับด้วย pcall ไม่ได้) ต้องตั้งเองและแจ้ง error ให้ชัด; key จากภายนอกใช้ `Vm.with_hash_key(SipKey.random())`
- แปลงค่า host↔Lua: ไม่มี metatable ข้ามไป, `nil` ถูกทิ้ง, ตารางวนไม่ได้, ส่ง function จาก host เข้า Lua ไม่ได้ → ตาราง `bru/req/res` ต้องสร้างด้วย prelude Lua, JSON null ต้องมี sentinel, array ว่างต้องมี marker

### 3.10 gRPC hooks
context: `bru, test, expect, assert` (ไม่มี `req/res`, `bru.runRequest` throw `not supported in gRPC scripts`) · `before_call_start` พัง = ไม่เรียก · `before_message_send` พัง = ข้อความนั้นส่งไม่ได้ (`Message N: …`) · `after_message_receive` พัง = แจ้งแล้วเรียกต่อ · `after_call_end` ครั้งเดียวหลังจบ · hook เข้าคิวตามลำดับข้อความ (`E/ipc/network/grpc-script-orchestration.js:108`) · event `grpc:script-error`, `grpc:test-results {scriptType,results,messageIndex}`
`bru.grpc.request{url,method,methodType,authMode,protoPath,name,metadata,messages,message{data,timestamp}}` metadata แก้ได้เฉพาะ `before_call_start` (`add({key,value}) upsert(k,v) remove(k) clear()`) · `bru.grpc.response{statusCode,statusText,messages,metadata,trailers,duration,message}` · messages: `all get(i=0) count find filter map each reduce toJSON`

### 3.11 `bru run [paths...]` (`C/commands/run.js:112-270`)
| option | ความหมาย / default |
|---|---|
| `-r` | ลงลึก; ไม่ให้ path = `./` + recursive |
| `--env` `--env-file` (.bru/.json/.yml) `--global-env` `--workspace-path` `--env-var k=v`(ซ้ำได้) `--global-env-var` | ไม่ให้ env ใช้ `presets.defaultEnvironment`; `.env` ที่ราก collection ทับ process env; global env ต้องมี workspace (หา `workspace.yml` ขึ้นไป) |
| `--sandbox safe(default)\|developer` `--cache-modules` `--experimental-cache-modules` | ของ JS → คำถามข้อ 4 |
| `-o/--output` `-f/--format json(default)\|junit\|html` `--reporter-json/-junit/-html <path>` | โฟลเดอร์ปลายทางต้องมี ไม่งั้น exit 2 |
| `--reporter-skip-all-headers` `--reporter-skip-headers a b` (ไม่สน case) `--reporter-skip-request-body` `--reporter-skip-response-body` `--reporter-skip-body` | ลบออกจากรายงาน |
| `--insecure` `--cacert` `--ignore-truststore` `--client-cert-config` `--noproxy` `--cache-ssl-session` `--http-version 1.1(default)\|2\|auto` `--disable-cookies` | `--insecure` และ client cert เป็น ⛔ ตาม goals → ต้อง error ชัด |
| `--tests-only` | เฉพาะที่มี `test(` (ตัด comment/string ก่อน) ใน tests/pre/post หรือมี assert เปิดอยู่; ของเราต้องสแกน `.lua` |
| `--bail` | หยุดเมื่อ request/test/assert พัง ที่เหลือ `skipped` `skipReason="bail"` |
| `--delay ms` `--tags a,b` `--exclude-tags` `--verbose` | พิมพ์ `Waiting for Xms or Ys before next request.` |

- exit: 0 ผ่าน, 1 มี fail/error, 2 ไม่มีโฟลเดอร์ output, 3 loop, 4 ไม่ได้อยู่ใน collection, 5 ไม่เจอไฟล์, 6 ไม่เจอ env, 7 `--env-var` ผิดรูป, 8 override ผิด, 9 format ผิด, 10 ไฟล์ไม่ถูก, 11 ไม่เจอ workspace, 12 global env ต้องมี workspace, 13 ไม่เจอ global env, 255 อื่น (`C/constants.js:10-40`)
- ws/grpc ถูกกรองออก (`WebSocket and gRPC requests are not supported in CLI`); ไฟล์ parse ไม่ได้ → เตือน แล้วใส่ในผลเป็น skipped; prompt var → skipped พร้อมข้อความ

### 3.12 รายงาน
- ตารางจอ `📊 Execution Summary`: Status `✓ PASS`/`✗ FAIL`, Requests (passed/failed/skipped/bail), Tests p/t, Assertions p/t, Duration (ms) แล้ว `Ran all requests - N ms`
- นับ: `isScriptError` ไม่นับเป็น test แต่ทำให้ request fail; `error` ที่ไม่มี fail = `errorRequests` (`bruno-common/src/runner/runner-summary.ts`)
- JSON (เยื้อง 2): `{summary, results[]}` แต่ละตัว `{test{filename}, request{method,url,headers,data}, response{status,statusText,headers,data,responseTime,…}, error, status, skipped, skipReason, assertionResults, testResults, preRequestTestResults, postResponseTestResults, nextRequestName, shouldStopRunnerExecution, runDuration(วินาที), suitename, name, path, iterationIndex}` ฟิลด์ summary ดู `runner-summary.ts:92-112`
- JUnit (`C/reporters/junit.js`): suite ต่อ request attr `name,file,errors,failures,skipped,tests,timestamp(ไม่มี Z),hostname,time(3 ตำแหน่ง)`; testcase `name,status,classname(path ไม่มีนามสกุล),time(=duration/จำนวน)`; assertion name = `"<lhs> <rhs>"`; request error → testcase เดียว `Test suite has no errors` + `<error>`; skipped → `Request skipped due to bail` / `Request Skipped` · ระวังหารศูนย์เมื่อไม่มี testcase
- HTML: หน้าเดียวใช้ Vue + Naive UI จาก unpkg (`bruno-common/src/runner/reports/html/template.ts:30-32`)

### 3.13 เขียนตัวแปรกลับไฟล์ (CLI)
env/global env/collection vars ที่สคริปต์แก้ถูกเขียนกลับ: ตัวที่ปิดอยู่คงไว้, ตัวที่สคริปต์ลบหายจากไฟล์, **secret เขียนค่าว่าง**, ค่าจาก `--env-var` ที่ไม่ถูกเปลี่ยนห้ามลงดิสก์, ไม่ก๊อปค่าจาก `extends`/`--env-file`, เขียนเมื่อเนื้อหาเปลี่ยนจริง, เก็บ `dataType` ตามชนิดค่า

### 3.14 `import` / `docs`
- `bru import openapi|wsdl|postman`: `-s` (ไฟล์/URL บังคับ), `-o` หรือ `-f` อย่างใดอย่างหนึ่ง, `-n`, `--collection-format bru|opencollection(default)` (postman ไม่มี), `--insecure`, `-g tags(default)|path`, `--auth-placement`, `--request-name-source summary|operationId|description|path`, `--preserve-scripts`, `-e` (postman env หลายไฟล์); URL timeout 30s จำกัด 10MB; สรุป `Imported N requests in M folders`
- `bru docs generate`: `-o`, `--envs`, `--exclude-envs`, `--all-envs` (ห้ามคู่ `--envs`), `--tags`, `--exclude-tags`, `--git-link/--no-git-link` (เปิด) · HTML เดิมดึง `api-docs.js` จาก `cdn.usebruno.com`

## 4. วิธีตรวจว่าเหมือนเดิม

| ที่ | จำนวน | ใช้เทียบ | ข้อจำกัด |
|---|---|---|---|
| `bruno-tests/collection/scripting` | 160 ไฟล์ .bru/.yml | พฤติกรรม `bru/req/res`, โมดูล | สคริปต์เป็น JS ต้องแปลเป็น `.lua` ด้วยมือ |
| `bruno-tests/collection/asserts/test-assert-combinations.bru` | 1 | parse operator/quote | ใช้ตรง ๆ ได้ |
| assert ทั้งหมดใน `bruno-tests`, `e2e`, `bruno-cli/tests` | 175 ไฟล์ .bru + .yml ที่มี `assertions:` | ตัวประเมิน + operator | ใช้ตรง ๆ ได้ |
| `bruno-tests/{sandwich_exec,sequential_exec}` | อย่างละ 1 collection | ลำดับ script | แปลเป็น Lua |
| `bruno-js/tests/*.spec.js` | 35 spec | header-list, cookie-list, res.getHeader, url, grpc, results | อ่านเป็นตารางเคสแล้วเขียน `*_tests.blood` |
| `bruno-query/tests/index.spec.ts` | 1 | query `res('..')` | แปลงได้ตรง |
| `bruno-cli/tests/{reporters,runner,integration,commands}` | ~20 ชุด integration | exit code, env, bail, persist, junit/html | เป็น Jest |
| `e2e/tests/{scripting,runner,script-errors}` | 80+46+17 ไฟล์, 41 spec | ลำดับ runner, ข้อความ error | UI spec เป็น Playwright ใช้เป็นเช็กลิสต์ |
| `bruno-requests` cookies + send-request spec | ยังไม่ได้นับ | jar, sendRequest | - |

- เซิร์ฟเวอร์ echo ที่ fixture ยิงหาคือ `bruno-tests/src` (Node) ต้องรัน Node หรือเขียนตัวแทนด้วย Blood (คำถามข้อ 6)
- วิธีที่แนะนำ: รัน CLI เดิมกับ collection ที่มีแต่ assertion เก็บ JSON/JUnit เป็น golden แล้วเทียบ (ตัด timestamp/hostname/time)

## 5. ชิ้นงาน (โฟลเดอร์ไม่ทับกัน)

| # | ชื่อ / โฟลเดอร์ | ทำอะไร | ต้องมีก่อน | ยาก | เกณฑ์เสร็จ |
|---|---|---|---|---|---|
| P0 | `script/engine/` (spike+ตัวรัน) | พิสูจน์: host layer ที่มี effect+state, HTTP ใน host call, Vm ซ้อน, ยกเลิก; API รัน phase | `blood pkg add lua` | ยาก: ยังไม่มีใครพิสูจน์ ผลเปลี่ยนแผน | test: host function อ่านจาก service จำลอง, Vm ซ้อน 2 ชั้น, ชน step limit ได้ error ชัด; บันทึกผลใน `.claude/knowledge/` |
| P1 | `script/value/` | JSON↔Lua, null, array marker, เลขใหญ่ | P0 | กลาง | property test ไป-กลับ รวม `[]`,`{}`,null |
| P2 | `script/errors/` | เลขบรรทัด (ตามคำตอบข้อ 2) + จัดรูป error/console | P0 | ยาก: อาจต้องแก้ package | runtime error จาก 3 เคสชี้บรรทัดถูก |
| P3 | `script/expect/` | `test`, `expect`, `jsonBody`, ผลลัพธ์ | P0, P1 | กลาง | ทุก chain ในข้อ 3.4 มีเคสผ่าน/ไม่ผ่าน |
| P4 | `script/schema/` | JSON Schema Draft-07 | P1 | ยาก: สเปกกว้าง | ชุดเคส Draft-07 ที่เลือกผ่าน + ข้อความ version ผิดตรงเดิม |
| P5 | `script/reqres/` | `req`, `res`, `headerList`, query | P1, ชนิด request/response กลาง | กลาง | เคสจาก `bruno-js/tests` + `bruno-query/tests` |
| P6 | `script/bru/` | ตัวแปร, runner flags, interpolate, utils | P0, โดเมนตัวแปร | ง่าย–กลาง: เป็นตาราง | ทุกแถว ✔ ในข้อ 3.1 มี test |
| P7 | `script/net/` | `sendRequest`, `runRequest`, cookies, sleep, onFail; ประกาศ service "รัน request ซ้อน" ให้ P10 implement (ตัดวงพึ่งพา) | P0, P6, HTTP+cookie jar | ยาก: ซ้อน+ยกเลิก | test ด้วยเครือข่ายจำลอง; ยกเลิกระหว่าง sleep หยุดทันที |
| P8 | `script/libs/` | base64, uuid, hash/HMAC, jwt, require ในคอลเลกชัน | P0 | กลาง | เวกเตอร์ทดสอบ + path ออกนอก collection ถูกปฏิเสธ |
| P9 | `assert/` | ตัวประเมิน path + 28 operator + `vars:post-response` | ชนิดกลาง, `{{}}` (ไม่ต้องรอ Lua) | กลาง | อ่าน fixture assert ทุกไฟล์ได้; ผล pass/fail ตรง golden |
| P10 | `runner/pipeline/` | ลำดับข้อ 3.7 + รวมระดับ | P3,P5,P6,P9, HTTP | กลาง | test ลำดับ sandwich/sequential และ error หยุดท่อน |
| P11 | `runner/collection/` | เรียง, tags, jump, delay, bail, ยกเลิก | P10, ตัวอ่าน collection | กลาง | เคสจาก 3.8 ครบ; `verify` สถานะ idle→running→cancel/done |
| P12 | `report/` | สรุป, JSON, JUnit, HTML แบบไม่มี JS | ชนิดผลลัพธ์จาก P10 (ตกลง type ก่อน ทำขนานได้) | ง่าย | เทียบ golden ของ JSON/JUnit |
| P13 | `cli/run/` | options, exit code, เขียนตัวแปรกลับ | P11, P12 | กลาง | exit code ทุกค่าใน 3.11 มี test |
| P14 | `cli/import/`, `cli/docs/` | คำสั่ง import และ docs | converters; ตัวอ่าน collection | import ง่าย / docs กลาง | รันกับ fixture ได้ไฟล์ที่เปิดกลับได้ |
| P15 | `runner/ui/` | หน้าจอ Runner | P11, โครง UI หลัก | กลาง | เทสต์ด้วย `ui.Scene` + `ui.FakeShell` |
| P16 | `script/grpc/` | hooks + `bru.grpc` | P3, P6, โดเมน gRPC | กลาง | 4 hook ตามกติกาพัง 3.10 |
| P17 | `script/fixtures/` | แปล fixture JS เป็น `.lua` (ให้ agent คนละตัวกับผู้เขียน API เพื่อตรวจไขว้) | ล็อกชื่อ API | ง่าย ปริมาณมาก | ทุกไฟล์มีผลคาดหวังจากสคริปต์ JS เดิม |

ลำดับ: P0 → (P1,P9,P12) → (P2,P3,P5,P6,P8) → (P4,P7,P10) → P11 → (P13,P15) → (P14,P16); P17 ขนานหลัง P3
ชนิดข้อมูลของผลลัพธ์ที่ runner, report และ UI ใช้ร่วมกันควรอยู่ `shared/` และกำหนดก่อน P10/P12

## 6. คำถามถึง user

1. **ชื่อ `expect` ใน Lua** (ก) terminator เป็นการเรียก + คำสงวนขึ้นต้นตัวใหญ่ `to.be.True()`, `to.Not.equal(1)`, `.And` (ข) ชื่อใหม่ `to.be.is_true()`, `to_not.equal(1)` (ค) เลิกทำแบบ chai ใช้ฟังก์ชันแบน `assert_eq(a,b)` — **แนะนำ ก** ใกล้ของเดิมสุด กติกาเดียวจำง่าย
2. **เลขบรรทัดของ error** (ก) คัดลอก `pkg/lua` เข้า repo แล้วเติมเลขบรรทัด/ชื่อไฟล์ (ข) ใช้ตามเดิม บอกแค่ไฟล์กับ phase (ค) รอ upstream — **แนะนำ ก** ถ้าไม่มีจะ debug สคริปต์ไม่ได้ แต่ต้องตามแก้เมื่อขยับรุ่น Blood
3. **assert และ `vars:post-response` เดิม** (ก) ตัวประเมินของเรารองรับ path, `[n]` 0-based, `["k"]`, `.length`, `.toString()`, `res("..q")` นอกนั้นขึ้น error บอกว่าไม่รองรับ (ข) เขียนเป็น Lua (1-based; ไฟล์จะใช้กับ Bruno จริงไม่ได้) — **แนะนำ ก**
4. **safe/developer และ option ของ JS** (`--sandbox`, `--cache-modules`, `isSafeMode()`) (ก) รับไว้แต่ไม่มีผล พร้อมคำเตือน `isSafeMode()`=true (ข) error — **แนะนำ ก** สคริปต์ CI เดิมไม่พัง
5. **HTML report / docs** (ก) สร้าง HTML+CSS ล้วน ไม่มี JS (พับด้วย `<details>` ไม่มีช่องค้นหา) (ข) ใช้ template เดิมที่โหลด JS จาก CDN — **แนะนำ ก**
6. **การตรวจเทียบ** อนุญาตให้รัน Bruno CLI และ server ทดสอบ (Node) บน Colab เพื่อสร้าง golden ไหม หรือเขียน server ทดสอบด้วย Blood อย่างเดียว — **แนะนำ** golden บน Colab ครั้งเดียว + server ทดสอบด้วย Blood (หมายเหตุ: goals.md ให้รัน Blood บนเครื่องนี้ แต่กฎ global ให้รันเทสต์บน Colab ควรยืนยันอีกครั้ง)
7. **ไลบรารีใน Lua** รอบแรกเอาแค่ base64, uuid, hash/HMAC, jwt, xml, require ในคอลเลกชัน; ไม่ทำ moment/cheerio/faker/npm — **แนะนำตามนี้**
8. **import Postman `--preserve-scripts`/แปลง `pm.*`** (ก) เก็บ JS ไว้ในไฟล์เฉย ๆ ไม่สร้าง `.lua` (ข) เขียนตัวแปลง JS→Lua — **แนะนำ ก** (ข ใหญ่มาก); ต้องตัดสินด้วยว่าจะเตือนอย่างไรเมื่อเปิด request ที่มีสคริปต์ JS แต่ไม่มี `.lua` (แนะนำ: ป้ายเตือน และ CLI เตือน ไม่เงียบ เพราะ test จะ "ผ่าน" โดยไม่ได้รันอะไร)

## ยังไม่ได้ตรวจ
- ไม่ได้รันอะไรเลย (รวม `lua` ของ Blood); พฤติกรรม Lua ข้างบนมาจาก README และซอร์สที่อ่านผ่านตัวสรุป
- layer ของ Blood ถือ state แบบแก้ได้และเรียก effect ได้แค่ไหน (guide ว่ารับได้แค่ `view`/`move`, `mut` เป็น error)
- `pairs` ของ `lua` รักษาลำดับ key หรือไม่ (มีผลต่อ JSON ที่ `setBody(table)`); parser ของเดิมจัดการเลขใหญ่ใน response อย่างไร (มี fixture ใช้ `res.body.numberBig.toString()`)
- `regex` ของ Blood เข้ากับ JS RegExp แค่ไหน; `jwt`, `xml` เขียนออกได้ครบหรือไม่; ไม่มีการค้นยืนยันว่าไม่มี JSON Schema package นอกจากรายชื่อใน `guide packages`
- เนื้อ template HTML เกินส่วน `<script>`; `bruno-converters` (โดเมนอื่น); UI ของ Runner และ RunConfigurationPanel อ่านแค่โครง
