# สถาปัตยกรรมและผังไฟล์

อ่านไฟล์นี้ก่อนเพิ่ม package, ย้ายไฟล์ หรือแก้งานที่ข้าม package ฉบับสั้นที่โหลดทุกครั้งคือ `.claude/rules/structure.md`

สถานะ 2026-12-29: **เป็นผังที่จะสร้าง ยังไม่มีโฟลเดอร์จริง**
ลองกับโครงจำลองใน Blood 0.0.26 แล้ว ชื่อทุกโฟลเดอร์ใช้ได้ และคอมไพเลอร์ปฏิเสธการเรียก package ที่ไม่ได้ประกาศกับการพึ่งกันเป็นวง
ยังไม่ได้ลองพร้อม package ของ Blood เช่น `ui` และ `http`

## 1. ภาพรวม

```text
bruno-blood/
├── apps/
│   ├── desktop/        แอปหน้าต่าง
│   └── cli/            คำสั่ง run, load, import, docs
├── pkg/                ตรรกะทั้งหมด หนึ่งโดเมนหนึ่ง package
├── bench/              วัดความเร็ว RAM และ CPU
├── compat/             ผลอ้างอิงจาก Bruno ตัวจริง และเทสต์ที่เทียบกับมัน
├── tools/              สคริปต์สร้าง .app และคิว compile
├── docs/               เป้าหมาย แผน ความคืบหน้า
└── workspace.blood · package.lock · blood-lint.json
```

หลักที่ใช้ตัดสินทุกครั้ง

1. **ตรรกะอยู่ `pkg/` หน้าจออยู่ `apps/desktop/`** แอปกับ CLI จึงใช้ตรรกะชุดเดียวกัน
2. **ชื่อเดียวกันทั้งสองฝั่ง** ตรรกะ mock อยู่ `pkg/mock/` หน้าจออยู่ `apps/desktop/mock/`
3. **ของที่เรียก macOS อยู่ `pkg/mac/` ที่เดียว** จะเพิ่มระบบอื่นภายหลังก็เพิ่ม package ข้าง ๆ ไม่ต้องรื้อ
4. **คอมไพเลอร์เป็นคนคุมชั้น** เรียก package ที่ไม่ได้อยู่ใน `deps` แล้ว `blood check` ไม่ผ่าน

## 2. ใครเรียกใครได้

อ่านจากล่างขึ้นบน ชั้นบนเรียกชั้นล่างได้ ห้ามย้อน

```text
apps/desktop                apps/cli
     │                          │
     ├── widget  (เฉพาะ desktop)  │
     ├── mock · ai (เฉพาะ desktop) │
     ├──────────── runner ───────┤
     ├────────── collection ─────┤
     ├──────── convert · request ┤
     ├────── script · net · store┤
     ├──────────── model ────────┤
     └──────────── mac ──────────┘   เสียบเข้ามาที่ main ของสองแอป
```

| Package | หน้าที่ | `deps` ของเรา |
|---|---|---|
| `model` | ชนิดข้อมูลกลาง และ service ที่ตรรกะต้องใช้ | – |
| `net` | การเชื่อมต่อ, HTTP/1.1, HTTP/2, WebSocket, gRPC, proxy | `model` |
| `store` | ข้อมูลของแอปเอง: การตั้งค่า, ค่าลับ, ประวัติ, index | `model` |
| `script` | รัน Lua, `bru` `req` `res` `expect`, assertion, อ่าน JavaScript | `model` |
| `request` | เตรียมและส่งหนึ่ง request: ตัวแปร, auth, cookie, redirect | `model` `net` |
| `convert` | แปลงรูปแบบอื่นเป็นของเราและกลับ, JavaScript เป็น Lua, โค้ดตัวอย่าง | `model` `script` |
| `collection` | ไฟล์ของเรา: อ่าน, บันทึก, ย้าย, workspace, environment, นำเข้า, Git | `model` `store` `convert` |
| `runner` | รันทั้งชุดพร้อมกัน, รายงาน, ยิงโหลด | `model` `net` `request` `script` `collection` |
| `mock` | mock server | `model` `convert` `collection` |
| `ai` | ผู้ช่วย AI | `model` `request` |
| `widget` | ชิ้นส่วนหน้าจอและช่องแก้โค้ด ไม่รู้จัก Bruno | – |
| `mac` | ทุกอย่างที่เรียก framework ของ macOS | `model` `net` |

สิ่งที่คอมไพเลอร์**ไม่ได้**กันให้ ผู้ตรวจต้องดูเอง

- `caps: []` ห้ามแค่ `provide` ฟังก์ชันที่เขียน `needs { std.sys.Fs }` ยังผ่าน `blood check` ดังนั้นใน `model`, `convert` และ `script` ห้ามมี `needs` ของไฟล์หรือเครือข่าย
- ใน `apps/desktop` ห้ามมี `needs { std.sys.Fs }` หรือ `std.sys.Net` นอก `main.blood`
- `widget` ห้ามรับชนิดจาก `model` ถ้าต้องใช้ แปลว่าไฟล์นั้นควรอยู่ใน `apps/desktop`

## 3. ข้างในแต่ละ package

ทุกโฟลเดอร์คือ namespace: `pkg/net/h1/` = `net.h1`

| Package | โฟลเดอร์ |
|---|---|
| `model/` | `contract/` service และ event ที่ใช้ข้าม package · ไฟล์ชนิดข้อมูลอยู่ชั้นบน เช่น `auth.blood` |
| `net/` | `loop/` วงรอ event และสัญญาของการเชื่อมต่อที่ `mac/tls` ทำตาม · `pool/` ใช้การเชื่อมต่อซ้ำ · `h1/` `h2/` `websocket/` `grpc/schema/` `grpc/call/` · `proxy/` · `decode/` คลายบีบอัดและ charset |
| `store/` | `disk/` เขียนแบบไม่ทิ้งครึ่งทาง · `secret/` · `history/` · `search/` |
| `script/` | `engine/` · `value/` JSON ↔ Lua · `trace/` เลขบรรทัด · `expect/` · `schema/` · `api/{http,bru,net,libs,grpc}/` คำสั่งใน Lua · `check/` assertion และตัวแปรจากคำตอบ · `js/` |
| `request/` | `vars/` · `fake/` · `prepare/` · `auth/{basic,sign,ntlm,oauth2}/` · `cookie/` · `redirect/` · `graphql/` · `send/` รวมทุกขั้น |
| `convert/` | `bru/` `yml/` `bundle/` · `postman/{read,write}/` · `openapi/{read,write,sync}/` · `insomnia/` `curl/` `swagger2/` `wsdl/` · `js/{lua,api,report}/` · `code/` |
| `collection/` | `format/` · `open/` สแกนและ index · `edit/` สร้าง ย้าย ลบ · `workspace/` · `environment/` · `watch/` · `exchange/{bruno,source,archive}/` นำเข้าและ zip · `discover/` · `git/` |
| `runner/` | `pipeline/` ลำดับสคริปต์ · `plan/` ใครรอใคร · `batch/` รันทั้งชุด · `report/` · `load/{engine,stats}/` |
| `mock/` | `engine/` · `files/` |
| `ai/` | `provider/` · `redact/` · `tools/` · `copilot/` |
| `widget/` | `theme/` · `control/` · `overlay/` · `input/` · `table/` · `split/` · `highlight/` · `editor/{core,tools,assist}/` |
| `mac/` | `tls/` · `keychain/` · `trash/` · `menu/` · `link/` `bruno://` · `crypto/` · `proxy/` |

`apps/desktop/` มีหนึ่งโฟลเดอร์ต่อหนึ่งหน้าจอ

| กลุ่ม | โฟลเดอร์ |
|---|---|
| โครงแอป | `shell/` `sidebar/` `tabs/` `session/` `notice/` |
| ทำงานกับ request | `request/{http,auth,script,graphql,grpc,websocket,app}/` · `response/{pane,body,timeline,stream,example}/` |
| จัดการข้อมูล | `workspace/` `collection/` `environment/` `variables/` `exchange/` `git/` `docs/` |
| รัน | `runner/` `load/` `mock/` `openapi/{sync,spec}/` |
| เครื่องมือ | `settings/` `cookie/` `security/` `devtools/` `terminal/` `ai/` |

## 4. ไฟล์ในโฟลเดอร์

**หน้าจอทุกหน้าใช้ชื่อไฟล์ชุดเดียวกัน** เปิดหน้าไหนก็รู้ทันทีว่าอะไรอยู่ตรงไหน

```text
apps/desktop/environment/
├── state.blood          ข้อมูลของหน้า และ Msg ทั้งหมด
├── view.blood           draw วาดอย่างเดียว
├── update.blood         on แก้ state อย่างเดียว
└── update_tests.blood
```

`view.blood` ยาวเกิน ~200 บรรทัด ให้แยกตามชิ้นบนจอ เช่น `view_row.blood` ครบ 3 ไฟล์แล้วพับเป็น `view/`

**ตรรกะ** ตั้งชื่อตามสิ่งที่ทำ ไฟล์ที่คนนอกเรียกอยู่ชั้นบนของโฟลเดอร์

```text
pkg/request/auth/basic/
├── digest.blood
├── digest_tests.blood
└── wsse.blood
```

- ห้ามมี `util` `helper` `common` `misc` และห้ามใช้ชื่อโฟลเดอร์ซ้ำในชื่อไฟล์ (`auth/auth_digest.blood`)
- ของที่ใช้จากสอง package ขึ้นไป ให้ย้ายลงชั้นล่างสุดที่ทั้งคู่เรียกได้ ไม่สร้างโฟลเดอร์รวม
- ใส่ `pub` เฉพาะของที่คนนอกใช้ ที่เหลือใส่ `priv`
- ห้ามสร้างโฟลเดอร์เปล่าหรือโฟลเดอร์เผื่ออนาคต

## 5. ข้อมูลไหลอย่างไร

**กดส่งหนึ่งครั้ง**

```text
desktop/request → runner/pipeline → request/send → net/h1 → mac/tls → server
                      │ สคริปต์ Lua       │ ตัวแปร auth cookie
desktop/response ← event (เริ่ม, ได้ข้อมูล, จบ, ยกเลิก) ←─────────┘
```

- `runner/pipeline` เป็นทางเดียวที่แอป CLI และการรันทั้งชุดใช้ จึงได้ผลเหมือนกัน
- คำสั่ง Lua ที่ใช้ค่าลับหรือเครือข่ายทำงานเมื่อผู้ใช้กดเชื่อถือ collection นั้นแล้วเท่านั้น
- `script` ส่ง request เองไม่ได้ `bru.sendRequest` เรียกผ่าน service ใน `model/contract/` ที่ `runner` เสียบให้ ทำให้ `script` กับ `request` ไม่ต้องพึ่งกัน
- `runner/load` ข้ามสคริปต์และ timeline แล้วใช้ `net` ตรง เพื่อไม่มีอะไรถ่วง

**ไฟล์** ข้อความบนดิสก์คือของจริง `store/search` และ index เป็นแค่สำเนาที่ลบแล้วสร้างใหม่ได้
`collection/watch` เป็นทางเดียวที่บอกแอปว่าไฟล์เปลี่ยน

**ค่าลับ** อยู่ใน Keychain ผ่าน `store/secret` ใช้ชนิด `model.Secret` ที่พิมพ์ลง log ไม่ได้ และถอดค่าจริงได้เฉพาะใน `request/send` · ประวัติ รายงาน timeline และไฟล์ส่งออกปิดบังค่าก่อนเขียน ไม่ใช่ตอนแสดง

## 6. กติกาของทางร้อน

ใช้กับ `net/`, `request/send/`, `script/engine/`, `runner/batch/`, `runner/load/`, `widget/editor/core/` และหน้าจอที่มีรายการยาว

- ไม่จอง RAM ใหม่ต่อ request หลังอุ่นเครื่องแล้ว ตรวจด้วย `std.perf.heap_allocs()`
- ไม่วนถามสถานะ ใช้ event ปลุก หน้าจอวาดใหม่เฉพาะตอนมีอะไรเปลี่ยน
- ใช้โค้ด Lua ที่แปลแล้วซ้ำได้ แต่ตัวรันต้องเริ่มสะอาดทุกสคริปต์ เพราะตัวแปร global ของ `lua.Vm` ค้างข้ามการรัน
- `mac/tls` ส่ง event เข้าคิวเดียวกับ `net/loop` ใช้ buffer ของผู้เรียก ไม่รอทีละการเชื่อมต่อ ไม่ใช้ `http.Tls` ของ Blood เป็นทางหลัก เพราะมันไม่มีสัญญาณบอกว่าพร้อมอ่าน
- ข้อมูลที่ `mac/tls` รับไปแล้วห้ามส่งซ้ำแม้หมดเวลา ไม่งั้น server จะได้ request สองครั้ง
- แก้ไฟล์ในกลุ่มนี้ต้องมีผลวัดจาก `bench/` ก่อนและหลัง

## 7. จะเพิ่มของใหม่ ทำที่ไหน

| อยากเพิ่ม | แก้ที่ |
|---|---|
| auth แบบใหม่ | ชนิดใน `model/auth.blood` → `request/auth/<ชื่อ>/` → ฟอร์มใน `desktop/request/auth/` → การเก็บใน `collection/format/` |
| นำเข้ารูปแบบใหม่ | `convert/<รูปแบบ>/` → ลงทะเบียนใน `collection/exchange/` หน้าจอและ CLI ได้เอง |
| โปรโตคอลใหม่ | `net/<ชื่อ>/` → `request/send/` → `desktop/request/<ชื่อ>/` |
| คำสั่งใน Lua | `script/api/` ถ้าต้องใช้ไฟล์หรือเครือข่าย ให้ประกาศ service ใน `model/contract/` |
| คำสั่ง CLI | `apps/cli/<คำสั่ง>/` มีแค่การอ่าน option และพิมพ์ผล |
| หน้าจอ | `apps/desktop/<ชื่อ>/` ตามข้อ 4 → ลงทะเบียนแท็บใน `shell/` |
| ชิ้นส่วน UI ที่ใช้หลายหน้า | `widget/<ชนิด>/` |
| ของที่ต้องเรียก macOS | service ใน `model/contract/` → ตัวจริงใน `mac/` → ตัวจำลองข้างเทสต์ |
| รองรับ Linux หรือ Windows | `pkg/linux/` หรือ `pkg/windows/` ที่ให้ service ชุดเดียวกับ `mac/` |

package ใหม่สร้างเมื่อเป็นโดเมนใหม่จริง หรือ `deps` ต่างจากของเดิม นอกนั้นเพิ่มเป็นโฟลเดอร์ แล้วอัปเดตตารางข้อ 2 กับ `structure.md` ใน commit เดียวกัน

## 8. ของที่มาจาก Bruno

`pkg` ของเราไม่ตรงกับ package ของต้นแบบทั้งหมด ใช้ตารางนี้หาโค้ดอ้างอิง (ใต้ `../bruno/packages/`)

| ของเรา | ต้นแบบ |
|---|---|
| `model` | `bruno-schema-types`, `bruno-schema` |
| `net`, `request` | `bruno-requests`, `bruno-common`, `bruno-electron/src/ipc/network` |
| `script` | `bruno-js`, `bruno-query` |
| `runner`, `apps/cli` | `bruno-cli`, `bruno-electron/src/ipc/network` |
| `convert` | `bruno-converters`, `bruno-lang`, `bruno-filestore`, `bruno-app/src/utils/curl` |
| `collection`, `store` | `bruno-electron/src/{ipc,app,store}`, `bruno-io`, `bruno-sqlite` |
| `mock` | `bruno-mock-server` |
| `widget`, `apps/desktop` | `bruno-app` |
