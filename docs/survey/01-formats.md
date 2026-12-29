# 01 — รูปแบบไฟล์และชนิดข้อมูลกลาง (ต้นแบบ commit 820a6da8d, สำรวจแบบอ่านอย่างเดียว)

ตัวย่อ path (ใต้ `/Volumes/SSD1TB/program-files/ME/bruno/packages/`): `L`=bruno-lang/v2/src · `F`=bruno-filestore/src/formats · `E`=bruno-electron/src ·
`C`=bruno-common/src · `S`=bruno-schema/src/collections/index.js · `T`=bruno-schema-types/src · `B`=`/Volumes/SSD1TB/caches/blood-src/v0.0.26/pkg/yaml` (package `yaml` ของ Blood)

## 1. สรุป
1. ทุกรูปแบบไฟล์วิ่งผ่านโมเดลกลางตัวเดียว (ไม่มีตัวแปลง bru↔yml ตรง ๆ) ต้องล็อกโมเดลนี้ก่อนงานอื่น (หัวข้อ 5.0)
2. Bruno **ไม่รักษา** คอมเมนต์ บรรทัดว่าง ลำดับ หรือ key ที่ไม่รู้จัก เพราะเขียนไฟล์ใหม่ทั้งไฟล์จากโมเดล เกณฑ์เสร็จข้อ 1 ใน `docs/goals.md` เข้มกว่าต้นแบบ ต้องตัดสินใจ (คำถาม Q1)
3. `.bru` ไม่มี syntax คอมเมนต์ และ block ที่ไม่รู้จักทำให้ parse ล้มทั้งไฟล์ (`L/bruToJson.js:44`, `:1315`)
4. ทั้ง `.yml` และ `.bru` มีข้อมูลที่เก็บไม่ได้หรือหายตอนบันทึก บางข้อเปลี่ยนพฤติกรรม (หัวข้อ 3.3)
5. `yaml` ของ Blood **ไม่มี API สร้าง/แก้เอกสาร** และตัวเขียนออกได้แค่ plain กับ double-quoted ต้องเขียน YAML writer เอง แถว "`.yml` ✅" ใน goals.md ถูกแค่ฝั่งอ่าน
6. รูปแบบเริ่มต้นของ collection ใหม่คือ `yml` (`bruno-filestore/src/constants.ts`)

## 2. รายการฟีเจอร์
`*` = `docs/goals.md` ยังไม่ได้พูดถึง · ขนาด S/M/L/XL

| # | ฟีเจอร์ | พฤติกรรมที่ต้องเหมือนเดิม | ต้นแบบ | ขนาด | ต้องมีก่อน | Blood |
|---|---|---|---|---|---|---|
| 1 | โมเดลกลาง | ดู 5.0 | `T/`, `S:489,622,690` | M | - | struct/enum, ไม่มี dyn |
| 2* | ตรวจ format | มี `opencollection.yml`=yml, ไม่งั้นมี `bruno.json`=bru, ไม่งั้น error | `E/utils/filesystem.js:360` | S | - | fs |
| 3 | อ่าน `.bru` request | grammar ครบตาม 3.1 | `L/bruToJson.js:44-200`, `L/utils.js` | XL | 1 | เขียนเอง (ไม่มี ohm) |
| 4 | เขียน `.bru` request | ลำดับ block คงที่ indent/quote/annotation ตรง | `L/jsonToBru.js:20-866`, `F/bru/index.ts:140` | L | 1,3 | เขียนเอง |
| 5 | `collection.bru` / `folder.bru` | block ชุดย่อย ค่าเริ่ม auth `none` | `L/collectionBruToJson.js:17`, `L/jsonToCollectionBru.js`, `F/bru/index.ts:274,325` | M | 3 | เขียนเอง |
| 6 | environment `.bru` | `extends`, `vars`, `vars:secret` (ชื่อเท่านั้น), `vars:externalsecrets:<type>`, `color` | `L/envToJson.js:26`, `L/jsonToEnv.js` | M | 3 | เขียนเอง |
| 7 | example block `.bru` | ซ้อน request/response ใน `example {}` | `L/example/` | M | 3 | เขียนเอง |
| 8 | request `.yml` | http, graphql, grpc, websocket, app, script | `F/yml/parseItem.ts:64`, `F/yml/stringifyItem.ts:9`, `F/yml/items/` | XL | 1 | `yaml` อ่านได้ เขียนเอง |
| 9 | `opencollection.yml`, `folder.yml` | config + ค่าระดับ collection ในไฟล์เดียว | `F/yml/parseCollection.ts`, `stringifyCollection.ts:71`, `parseFolder.ts` | M | 8 | เหมือนข้อ 8 |
| 10 | environment `.yml` | ตัวแปร typed, secret ไม่มีค่า, externalSecrets | `F/yml/parseEnvironment.ts`, `stringifyEnvironment.ts` | S | 1 | เหมือนข้อ 8 |
| 11* | `bruno.json` | JSON indent 2 ไม่มี newline ท้าย; `version:"1"` คือเลข schema, version ของผู้ใช้อยู่ `collectionVersion` | `E/utils/transformBrunoConfig.js:10,47`, `E/app/collections.js:19,61`, `E/ipc/collection.js:1938` | S | 1 | `std.json` |
| 12* | `.env` / process env | ลำดับทับ: process < `.env` ของ workspace < ของ collection; มีแค่ไฟล์ `.env` ที่ตั้งค่า (`.env.*` แค่แสดง) | `E/store/process-env.js:20-28`, `E/app/dotenv-watcher.js`, `L/dotenvToJson.js` (ใช้ npm `dotenv`) | S | - | เขียน parser เอง |
| 13* | `workspace.yml` | info, collections[], specs[], docs; บล็อกจัดการเองใน `.gitignore` | `E/utils/workspace-config.js:13,234,251,304` | M | 2 | writer เอง |
| 14* | global environment | อยู่ `<workspace>/environments/*.yml` เสมอ เปลี่ยนชื่อแล้วแก้ `extends` ของตัวอื่น | `E/store/global-environments.js` | S | 10,13 | - |
| 15* | สแกนต้นไม้ collection | ignore `node_modules`,`.git` + `config.ignore`, `mocks/` ที่รากเท่านั้น, `.env*`; ลึก 20; ไฟล์เสียแสดงเป็น item ที่มี error | `E/app/collection-watcher.js:35,130-150,911-942`, `C/collection/index.ts:46` | M | 3-10 | `watch`, fs |
| 16* | ลำดับ `seq` และการเรียง sidebar | folder → app → request (ดู 3.4) | `C/collection/index.ts:6`, `bruno-app/src/utils/collections/index.js:980`, `E/ipc/collection.js:1715` | S | 1 | - |
| 17* | ตั้งชื่อไฟล์ / สร้าง / clone / ย้าย | sanitize, ชื่อสงวน Windows, `X copy`, `X copy 2`; collection ใหม่มี `.gitignore` | `C/utils/naming.ts:26,39,82,116`, `E/ipc/collection.js:199,273,1118-1890`, `E/utils/filesystem.js:11` | M | 15 | fs |
| 18 | ค่าลับ (เก็บนอกไฟล์) | ไฟล์ env มีแค่ชื่อ ค่าอยู่ store แยกตาม path collection + ชื่อ env | `E/store/env-secrets.js:28-33`, `E/utils/encryption.js:6-7` | M | 10 | Keychain ผ่าน `ui.desktop` |
| 19* | ตรวจ/เติมค่าตอนบันทึก | schema ห้าม key แปลก เติม default (เช่น ws `timeout` 30000) | `S:42,489,585,622,690` | M | 1 | refinement type / validate เอง |
| 20* | แปลง collection bru → yml | อ่านครบก่อนค่อยเขียน มี backup/rollback ยกเลิกได้ ไม่ทับ `.yml` เดิม; แก้ `bru.runRequest("x.bru")` ในสคริปต์ | `E/ipc/yml-migration.js:381` | M | 3-10 | ต้องตัดสินว่าทำกับ `.lua` อย่างไร |
| 21 | ไฟล์ mock server | `mocks/*.yml` ของ workspace, `mockserver: 2.0.0` | `F/yml/mock-server/` | M | 8 | เจ้าของงาน mock server |
| 22* | shim ไฟล์รุ่นเก่า | `runtime.auth` (v3.0.0-rc1) → `<protocol>.auth`; example สลับ status/statusText; proxy รูปแบบเก่า | `F/yml/parseItem.ts:28-60`, `F/bru/index.ts` (bruExampleToJson) | S | 3,8 | - |
| 23 | ไฟล์ `.lua` ข้าง request | เปลี่ยนชื่อ/ย้าย/คัดลอก/ลบพร้อม request เตือนไฟล์กำพร้า (ไม่มีในต้นแบบ) | goals.md | S | 17 | fs |

## 3. รายละเอียดที่พลาดง่าย

### 3.1 `.bru` — block และ field ทั้งหมด
- request: `meta{name,type,seq,tags[]}` · method `get post put delete patch options head connect trace` หรือ `http{method,...}` ด้วย `{url,body,auth}` · `grpc{url,method,body,protoPath,auth,methodType}` · `ws{url,body,auth,methodType}`
- `query` (เก่า), `params:query`, `params:path`, `headers`, `metadata`
- `auth:` + `basic{username,password}` `digest` `wsse` (เหมือน basic) `ntlm{+domain}` `bearer{token}` `apikey{key,value,placement}`
  `awsv4{accessKeyId,secretAccessKey,sessionToken,service,region,profileName}`
  `oauth1{consumer_key,consumer_secret,access_token,token_secret,callback_url,verifier,signature_method,private_key(@file),timestamp,nonce,version,realm,placement,include_body_hash}`
  `akamai-edgegrid{accessToken,clientToken,clientSecret,nonce,timestamp,baseURL,headersToSign,maxBodySize}`
  `oauth2{grant_type,username,password,callback_url,authorization_url,access_token_url,refresh_token_url,client_id,client_secret,scope,state,pkce,credentials_placement,credentials_id,token_source,token_placement,token_header_prefix,token_query_key,auto_fetch_token,auto_refresh_token}` (field ต่างกันตาม grant; grant ที่ไม่รู้จัก = `{}`)
- `auth:oauth2:additional_params:{auth_req,access_token_req,refresh_token_req}:{headers,queryparams,body}` (auth_req ไม่มี body)
- `body` (เก่า=json), `body:json|text|xml|sparql|graphql|graphql:vars|form-urlencoded|multipart-form|file`, `body:grpc{name,content}`, `body:ws{name,type,content,selected}` (grpc/ws ซ้ำได้ หนึ่ง block ต่อ message)
- `vars:pre-request`, `vars:post-response`, `assert`, `script:pre-request|post-response|grpc:before-call-start|grpc:before-message-send|grpc:after-message-receive|grpc:after-call-end`, `tests`, `docs`
- `app{code,enabled}`, `settings{encodeUrl,timeout(number|inherit|0),followRedirects,maxRedirects,forwardAuthorizationHeader,keepAliveInterval,omitHeaders[]}`, `example{}` ซ้ำได้
- example: `name, description, request{url,method,mode,params:query,params:path,headers,body:*}, response{headers,status{code,text},body{type,content}}`; ค่าเริ่ม status 200 `OK`
- collection/folder: `meta, query, headers, auth{mode}, auth:*, vars:pre-request, vars:post-response, script:pre-request, script:post-response, tests, docs` เท่านั้น

### 3.2 syntax และลำดับเขียน
- block ปิดด้วย `}` ที่คอลัมน์ 0 (`L/bruToJson.js:59`) เนื้อ indent 2 ตอนอ่านถอด 2 ออก; newline รับ `\r?\n`, ตัวเขียนใช้ `\n`; ผลของ CRLF ในเนื้อ textblock ยังไม่ได้ตรวจ
- คู่ `key: value` ค่า trim; `~` = disabled; key ที่มี `: " { }` หรือช่องว่าง ต้องใส่ `"..."` (`L/utils.js:142`); `assert` ไม่ quote และ key ห้ามมี `:`
- ค่าหลายบรรทัด `'''` ตอนอ่านตัด 4 ตัวอักษรแรกทุกบรรทัด (`L/bruToJson.js:510-515`); env/collection ใช้กติกา 4 ช่องเช่นกัน
- `list` (`tags`, `omitHeaders`) รับแค่ตัวอักษร ตัวเลข `_ -` (`L/bruToJson.js:117`)
- annotation `@name(args)` บรรทัดก่อนคู่: arg แบบ `'..'`, `".."` (escape `\r\n\t\"\\`), ไม่ quote, หรือ `'''`; `@description` → description; ใน `vars:pre-request` `@number @boolean @object @string` → dataType; `@name` ที่หน้า key = local
- ค่าเริ่ม: `meta.seq=1`, `meta.type=http` (`:529-541`); `meta.type` graphql/grpc/ws → `graphql-request` ฯลฯ; method เก็บตัวใหญ่ (ยกเว้น grpc) เขียนตัวเล็ก
- ลำดับ block ตอนเขียน: meta, method|grpc|ws, params:query, params:path, headers, metadata, auth:{awsv4,basic,wsse,bearer,digest,ntlm,oauth1,oauth2+additional,apikey,akamai}, body:{json,text,xml,sparql,form-urlencoded,multipart-form,file,graphql,graphql:vars,grpc,ws}, vars:pre-request, vars:post-response, assert, script:*, tests, app, settings, docs, example*
- รายการ enabled ถูกย้ายขึ้นก่อน disabled (`L/jsonToBru.js:121-175`); `params:path` เสียสถานะ disabled และไม่ quote (`:147-150`); `auth:ntlm` มีบรรทัดว่างเกินก่อน `}`
- block body เขียนเฉพาะเมื่อมีเนื้อ; auth block ทุกชนิดที่มีข้อมูลถูกเขียน ไม่ใช่แค่ mode ที่เลือก
- ค่า multipart/file: `@file(a|b)`, ` @contentType(x)`; `body:file` ใช้ `~` = ไม่ได้เลือก
- ไฟล์ ≥ 2.5MB ใช้ทางอ่านแบบตัด body ก่อน (`E/app/collection-watcher.js:35`, `F/bru/utils/request-parse-and-redact-body-data.ts`)

### 3.3 `.yml` — field ทั้งหมด และส่วนที่ต่างจาก `.bru`
- http: `info{name,type:http,seq,tags,description}`, `http{method,url,headers[{name,value,description,disabled}],params[{name,value,type:query|path,...}],body,auth}`,
  `runtime{variables[{name,value|{type,data},description,disabled}], scripts[{type:before-request|after-response|tests,code}], assertions[{expression,operator,value,description,disabled}], actions[{type:set-variable,phase:after-response,selector{expression,method:jsonq},variable{name,scope},...}]}`,
  `settings{encodeUrl,timeout,followRedirects,maxRedirects,forwardAuthorizationHeader,omitHeaders[]}` (เขียนเสมอ), `examples[{name,description,request,response{status,statusText,headers,body{type,data}}}]`, `app{enabled,code}`, `docs`
- body: `{type:json|text|xml|sparql,data}`; `form-urlencoded data[{name,value}]`; `multipart-form data[{name,type:text|file,value:string|array,contentType}]`; `file data[{filePath,contentType,selected}]`
- graphql: `info.type:graphql`, `graphql{method(ค่าเริ่ม POST),url,headers,params,body{query,variables},auth}`, runtime/settings/docs
- grpc: `grpc{url,method,methodType,protoFilePath,metadata[],message: string|[{title,message}],auth}`, runtime{variables,scripts(+`grpc:*` 4 ชนิด),assertions}, docs
- websocket: `websocket{url,headers,message:{type,data}|[{title,selected,message}],auth}`, runtime{variables,scripts}, `settings{timeout,keepAliveInterval}`, docs
- app: `info{name,type:app,seq,tags}, code` · script: `type: script` (อยู่ราก ไม่ใต้ info), `script:`
- `folder.yml`: `info{name,type:folder,seq,tags}`, `request{headers,auth,variables,actions,scripts}`, `docs{content,type:text/markdown}`
- `opencollection.yml`: `opencollection:"1.0.0"`, `info{name,version}`, `config{protobuf{protoFiles[{type:file,path}],importPaths[{path,disabled}]},proxy{disabled,inherit,config{protocol,hostname,port,auth{username,password,disabled},bypassProxy}},clientCertificates[{domain,type:pem|pkcs12,certificateFilePath,privateKeyFilePath,pkcs12FilePath,passphrase,disabled}]}`,
  `request{headers,auth,variables,actions,scripts,settings{http{httpVersion},graphql{httpVersion}}}`, `docs`, `bundled:false`, `extensions{bruno{ignore[],presets{request{type,url},defaultEnvironment},scripts{additionalContextRoots[],flow:sandwich|sequential},openapi[]}}`
- env: `name, extends, color, variables[{name,value|{type,data},disabled,description}|{secret:true,name,type}], externalSecrets{type,variables[]}`
- auth: ค่า `inherit` เป็น string, `none` = ไม่เขียน (`F/yml/common/auth.ts:182-187`); oauth2 ใช้ชื่อคนละชุด (`flow, credentials{clientId,clientSecret,placement}, resourceOwner, pkce{}|{disabled:true}, tokenConfig{id,source,placement}, settings{autoFetchToken,autoRefreshToken}, additionalParameters{authorizationRequest,accessTokenRequest,refreshTokenRequest}`); flow `resource_owner_password_credentials` = `password`
- assert: `.bru` เก็บ `"op value"` เป็น string; yml แยก `operator`/`value`; คำแรกไม่ใช่ operator → `eq` (`F/yml/common/assertions.ts`) operator: eq neq gt gte lt lte in notIn contains notContains length matches notMatches startsWith endsWith between isEmpty isNotEmpty isNull isUndefined isDefined isTruthy isFalsy isJson isNumber isString isBoolean isArray
- การจัดรูป: indent 2, `lineWidth 0`, PLAIN เป็นหลัก (`F/yml/utils.ts:4-11`) เว้นบรรทัดว่างก่อน key บนสุด `info http graphql grpc websocket routes runtime settings examples docs items request`; npm `yaml` 2.9.1 (quote เมื่อจำเป็น, หลายบรรทัดเป็น block `|-`)

| ข้อมูล | `.bru` | `.yml` |
|---|---|---|
| `script` (js item) | ไม่มีรูปแบบ | มี |
| `query` ระดับ collection/folder | อ่านได้ แต่ถูกทิ้ง (`F/bru/index.ts:274-285`) | ไม่มี |
| auth ของ mode ที่ไม่ได้เลือก | เก็บ | **หาย** |
| annotation ที่ไม่ใช่ description/dataType | เก็บ | **หาย** (`F/yml/common/variables.ts`) |
| post-response var แบบ local | เก็บ | เขียน `scope:request` แต่อ่านกลับ `local:false` (`F/yml/common/actions.ts:25,64`) |
| oauth2 additional param ที่ปิดไว้ | เก็บ (`~`) | **กลับมาเปิด** (`F/yml/common/auth-oauth2.ts:40-58`, `:329`) |
| graphql `omitHeaders`, examples, app | มี | **หาย** |
| grpc post-response vars, examples, settings | มี | **หาย** |
| ws assertions, post-response vars | มี | **หาย** |
| ค่า config ระดับ collection | `bruno.json` | `opencollection.yml` (key แปลกหายหมด, `extensions: {}` เขียนแม้ว่าง, proxy `inherit` ถูกเติม) |

### 3.4 ผังดิสก์และ seq
- bru: `bruno.json`, `collection.bru`, `<folder>/folder.bru`, `<request>.bru`, `environments/<ชื่อ>.bru` · yml: `opencollection.yml`, `folder.yml`, `<request>.yml`, `environments/<ชื่อ>.yml` · ทั้งคู่ `.env`
- ชื่อ env = ชื่อไฟล์; ชื่อ folder = `meta.name` ไม่งั้นชื่อโฟลเดอร์; request ที่แสดง = `meta.name/info.name` ไม่ใช่ชื่อไฟล์
- เรียง folder: ตามตัวอักษร แล้วแทรกตัวที่มี seq จำนวนเต็มบวกไว้ตำแหน่ง `seq-1`; app และ request เรียงตาม seq ตัวเลข
- uid ไม่อยู่ในไฟล์: request สุ่มต่อ path ในหน่วยความจำ (`E/cache/requestUids.js:18`), collection/env = hash ของ path
- yml: request ชื่อ `collection` ที่รากเป็นไฟล์ปกติ แต่จะได้ `collection.lua` ชนกับสคริปต์ระดับ collection (อนุมานจาก `E/app/collection-watcher.js:150,705`; คำถาม Q3)
- workspace: `workspace.yml`, `collections/`, `environments/`, `specs[]`, `mocks/`; path เขียนแบบ posix สัมพัทธ์ เก็บ absolute ถ้าต้องถอย `..` เกิน 2; key บนสุดที่ไม่รู้จักถูกทิ้ง; ชื่อ/path ใส่ double quote เสมอ (เขียนด้วยมือ ไม่ใช้ library)
- ค่าลับ `$00:` เข้ารหัสด้วย Electron safeStorage, `$01:` AES-256-CBC จาก machine id (`E/utils/encryption.js`) แอป Blood ถอด `$00` ตรง ๆ ไม่ได้ (วิธีถอดผ่าน Keychain ยังไม่ได้ตรวจ)

### 3.5 อ่านแล้วเขียนกลับ: อะไรรอด อะไรหาย
- ต้นแบบไม่เขียนไฟล์ถ้าไม่มีการบันทึก แต่พอบันทึกคือ serialize ใหม่ทั้งไฟล์: คอมเมนต์ yml, บรรทัดว่างเอง, ลำดับ key/block, รูปแบบ quote, key ที่ไม่รู้จัก **หายทั้งหมด** (`save-environment` ข้ามการเขียนเฉพาะเมื่อผลเท่าเดิมทุกตัวอักษร)
- `.bru`: key แปลกใน auth/`settings`/`http` ถูกทิ้งเงียบ; `meta` เก็บ key แปลกไว้; block แปลก = parse error; error ใน `example` ถูกเก็บเป็น `{error}` (เสี่ยงเนื้อ example หายตอนบันทึก ยังไม่ได้พิสูจน์)
- `.claude/rules/dsl-changes.md` เขียนว่า "Round-trip must be lossless" และห้ามทิ้ง field ที่ไม่รู้จัก แต่โค้ดจริงไม่ได้ทำ ให้ยึดโค้ด; กฎอื่นที่ต้องรับมา: เพิ่ม DSL แบบ optional เท่านั้น, description เป็น string ภายใน (yml อ่าน string หรือ `{content}`), bru กับ yml ต้องแก้คู่กัน, migrate ตอนอ่าน

### 3.6 `yaml` ของ Blood (ตรวจจาก `B/`)
- public: parse/inspect/`resolve`/`as_*` และ `emit`, `emit_with`, `emit_with_src` เท่านั้น ไม่มี add/set/remove; ฟิลด์ของ `Doc` และ node เป็น `priv` ทั้งหมด (`B/doc.blood:253-278`) จึงประกอบเองจากข้างนอกไม่ได้
- ตัวเขียน: scalar ออกได้แค่ plain หรือ double-quoted (`B/emit.blood:323-359`) block `|-` กลายเป็นบรรทัดเดียวมี `\n`; คอมเมนต์ถูกข้ามตอน parse (`B/parse.blood:794-803`); `EmitOptions` มีแค่ `indent, explicit_start, canonical` (`B/doc.blood:57`)
- `Options.allow_duplicate_keys` ค่าเริ่ม `true` (`B/doc.blood:45`) ต้องตั้ง `false` ถ้าจะ error แบบต้นแบบ (พฤติกรรม npm `yaml` กับ key ซ้ำ ยังไม่ได้ตรวจในโค้ด)
- สรุป: ใช้ `yaml` อ่านอย่างเดียว เขียน writer เองเฉพาะ subset ที่ Bruno ใช้ (map, seq, string, number, bool, block literal, quote แบบ npm `yaml`)

## 4. วิธีตรวจว่าเหมือนต้นแบบ
- ไฟล์ตัวอย่างใน git: `.bru` 833 ไฟล์ (`e2e/tests` 472, `packages/bruno-tests` 288, `bruno-cli` 38, `bruno-lang` 33, อื่น 2), `opencollection.yml` 155, `.yml` รวม 739 (นอก `.github`/docker อาจมีไฟล์ที่ไม่ใช่ collection ปน), `bruno.json` 179, `workspace.yml` 19, `collection/folder.{bru,yml}` 173
- เทสต์เดิม 56 spec: `bruno-lang/v2/tests/` (มี `examples/fixtures/{bru,json}` อย่างละ 21, `settings/`, `custom-methods/`), `bruno-filestore/src/formats/**/*.spec.*`, `bruno-schema/src/collections/*.spec.js` แปลง case เป็น `*_tests.blood` ได้ตรง ๆ
- golden: รันตัว parse/stringify ของต้นแบบกับทุก fixture ครั้งเดียว (ต้องใช้ node ให้รันบน Colab ตามกฎเครื่องนี้) เก็บ (ก) โมเดลเป็น JSON (ข) ข้อความหลังเขียนกลับ (ค) รายการไฟล์ที่ต้อง error
- เกณฑ์ 4 ชั้น: อ่านได้โมเดลตรง golden · เขียนใหม่ตรง golden ทุกไบต์ · เปิดแล้วบันทึกโดยไม่แก้ = ไบต์เดิม · แก้หนึ่ง field แล้ว diff เฉพาะจุดนั้น
- property test: `parse(write(m)) == m` ครอบ quote, `'''`, `}` ในเนื้อ, unicode, CRLF
- license ต้นแบบเป็น MIT (`license.md`) ถ้าคัดลอก fixture ให้ติดข้อความ license

## 5. ชิ้นงานที่เสนอ

### 5.0 ชนิดที่ต้องล็อกก่อน (ชิ้น F1)
- `UidRef` (ในหน่วยความจำ), `KeyValue{name,value,description,enabled,annotations}`, `Annotation{name,value}`, `TypedValue/DataType(string,number,boolean,object)`, `Variable{+local,data_type}`, `Param{+kind query|path}`, `Assertion{+operator}`
- `Auth` เป็น enum mode + **ช่องเก็บ config ของทุกชนิดพร้อมกัน** (inherit, none, awsv4, basic, bearer, digest, ntlm, oauth1, oauth2 + additional params, wsse, apikey, akamai)
- `Body` (mode + ข้อมูลทุกชนิดพร้อมกัน: json,text,xml,sparql,form,multipart,file,graphql), `GrpcMessage`, `WsMessage`, `Script{pre,post,grpc 4 ช่วง}`, `tests`, `docs`, `Settings` (HTTP/WS แยก, timeout เป็น enum number|inherit)
- `HttpRequest`, `GraphqlRequest`, `GrpcRequest`, `WsRequest`, `Example`, `App`, `ScriptFile`, `Item` (enum ชนิด + name, seq, tags, filename, pathname, parse_error), `FolderRoot`, `CollectionRoot`, `CollectionConfig` (ignore, presets, proxy, client certs, protobuf, scripts.flow, openapi), `Environment{vars,extends,color,external_secrets}`, `Workspace`
- `SourceDoc{format, ไบต์เดิม, รายการ block/key พร้อมช่วงตำแหน่งและธง dirty}` เพื่อรักษาส่วนที่ไม่ได้แก้ (ขึ้นกับ Q1 ต้องตัดสินก่อนเริ่ม F1)
- สัญญาฟังก์ชัน: `parse_*(bytes) -> (Model, SourceDoc) fails {ParseError{path,line,col,msg}}`, `write_*(Model, ?SourceDoc) -> str`; ไม่แตะ fs (fs อยู่ชิ้น F10)

| ชิ้น | ทำอะไร | โฟลเดอร์เจ้าของ | รอ | ความยาก | เสร็จเมื่อ |
|---|---|---|---|---|---|
| F0 golden | สคริปต์สร้าง golden จากต้นแบบ + คัดลอก fixture | `compat/` | - (เริ่มได้เลย) | กลาง: ต้องเรียก parser เดิมบน Colab | มี golden ครบทุก `.bru`/`.yml` พร้อมรายการ error และรายการข้อมูลที่ต้นแบบทำหาย |
| F1 model | ชนิดใน 5.0 + สัญญาฟังก์ชัน | `model/` | Q1 | ยาก: ผิดแล้วทุกชิ้นต้องแก้ | `blood check` ผ่าน มีตารางจับคู่ทุก field ใน 3.1/3.3 กับชนิด |
| F2 yaml writer | writer ให้ผลตรง npm `yaml` 2.9.1 ตาม option ใน 3.3 | `yaml_out/` | - | ยาก: กติกา quote/block มีกรณีขอบมาก | อ่าน `.yml` golden แล้วเขียนได้ตรงทุกไบต์ |
| F3 bru syntax | แตก block พร้อมตำแหน่ง, pair/list/annotation/`'''`, ตัวช่วยเขียน | `bru/syntax/` | - | ยาก: แทน PEG ด้วยมือ | ต่อ block กลับได้ไบต์เดิมทุกไฟล์; รับ/ปฏิเสธตรง golden |
| F4 bru request | อ่าน/เขียน request + `settings`, `app` | `bru/request/` | F1,F3 | ยาก: block ~60 ชนิด | golden request ตรงทั้งโมเดลและข้อความ |
| F5 bru อื่น | collection, folder, env, dotenv | `bru/root/` | F1,F3 | กลาง | golden กลุ่มนี้ตรง |
| F6 bru example | block `example` | `bru/example/` | F1,F3 | กลาง: indent ซ้อนหลายชั้น | fixtures 21 คู่ผ่าน |
| F7 yml auth | auth ทุกชนิดรวม oauth2 | `yml/auth/` | F1 | กลาง: ชื่อ field ต่างจาก bru | port `auth-oauth2.spec.ts` ผ่าน และข้อ disabled param เป็นไปตาม Q2 |
| F8 yml item | http, graphql, grpc, ws, app, script, examples | `yml/item/` | F1,F2,F7 | ยาก | golden item ตรง |
| F9 yml root | opencollection, folder, environment | `yml/root/` | F1,F2,F7 | กลาง | golden กลุ่มนี้ตรง |
| F10 collection store | ตรวจ format, สแกน, ignore, เรียง seq, ตั้งชื่อ, สร้าง/ย้าย/ลบพร้อม `.lua`, `bruno.json`, เขียนแบบปลอดภัย | `collection/` | F4,F5,F8,F9 | กลาง: กรณีขอบของ fs | เปิด collection ใน fixtures ได้ครบ; เปิด+บันทึกไม่แก้ = `git diff` ว่าง |
| F11 workspace | `workspace.yml`, global env, ลำดับ env var, `.gitignore`, index ค่าลับ | `workspace/` | F2,F5,F9 | กลาง | อ่าน/เขียน `workspace.yml` fixtures 19 ไฟล์ตรง golden |

งานที่ทำพร้อมกันได้ทันที: F0, F2, F3 (ไม่ต้องรอโมเดล) แล้ว F4/F5/F6 และ F7→F8/F9 · mock server (ข้อ 21) และ migration (ข้อ 20) มอบให้ชิ้นของโดเมนนั้นหลัง F8

## 6. คำถามถึง user
- **Q1** "ส่วนที่ไม่ได้แก้ต้องเหมือนเดิม" ระดับไหน
  ก. (แนะนำ) ไม่แก้ = ไม่เขียนไฟล์; แก้แล้วเขียนใหม่เฉพาะ block ของ `.bru` / key ที่แก้ของ `.yml` ส่วนอื่นคงไบต์เดิม · ข. รักษาถึงระดับบรรทัดภายใน block ที่แก้ด้วย (งานมากกว่า) · ค. ทำแบบ Bruno คือเขียนใหม่ทั้งไฟล์ (ง่ายสุด ต้องแก้ goals.md)
- **Q2** ข้อที่ Bruno เองทำข้อมูลหาย (ตาราง 3.3) ก. (แนะนำ) ไม่ลอกบั๊ก: เก็บของเดิมในไฟล์ไว้ และไม่เพิ่ม field ใหม่ที่ Bruno อ่านไม่ออก; ของที่รูปแบบ yml ไม่มีช่องเก็บให้เตือนก่อนบันทึก · ข. ลอกพฤติกรรมให้ตรงทุกข้อ
- **Q3** request ชื่อ `collection` ที่รากของ collection แบบ yml ชนกับ `collection.lua` ก. (แนะนำ) ห้ามสร้างชื่อนี้ ของเดิมให้เตือนและไม่ผูก Lua รายตัว · ข. เปลี่ยนชื่อไฟล์สคริปต์ร่วม (เปลี่ยนสิ่งที่ตัดสินแล้ว)
- **Q4** ค่าลับที่เก็บใน Bruno เดิม ก. (แนะนำ) ให้ผู้ใช้กรอกใหม่ เก็บใน Keychain · ข. สำรวจวิธีนำเข้า (ยังไม่รู้ว่าทำได้)

## ยังไม่ได้ตรวจ
- ไม่ได้รันอะไรเลย (ไม่มีการ compile Blood หรือรันเทสต์) ข้อสรุปมาจากการอ่านโค้ด
- แหล่ง span ของ node ใน `yaml` ที่เปิดให้ใช้ (จำเป็นถ้าเลือก Q1 ก. ฝั่ง yml; ถ้าไม่มีต้องแบ่ง key เองจากข้อความ)
- `safeWriteFile` (เขียนแบบ atomic หรือไม่), key แปลกใน `bruno.json` รอดผ่านการโหลด+บันทึก config หรือไม่ (rename รอด), CRLF
- `transformProxyConfig` (`@usebruno/requests`), `default-workspace.js` ส่วน migrate, บันทึกจากฝั่ง renderer รายละเอียด (`bruno-app/src/utils/collections/index.js:717` ตัดเฉพาะ field ที่รู้จัก และแทน tab ด้วยช่องว่างใน json body/grpc/ws `:533-547,816`)
- `packages/bruno-lang/v1` และ converters (นอกขอบเขตนี้)
