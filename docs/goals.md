# เป้าหมาย

เขียนแอป [Bruno](https://github.com/usebruno/bruno) (API client) ใหม่ทั้งแอปด้วยภาษา [Blood](https://blood-lang.org/)
รวมหน้า UI ที่วาดเองผ่าน GPU ไม่มี Electron, React, Node หรือ webview
เป้าหลักคือ **test API ได้เร็วกว่าเดิมให้มากที่สุด และใช้ RAM กับ CPU น้อยระดับโปรแกรมภาษา Rust** แล้วใช้งานจริงได้
วิธีทำ ชิ้นงาน และตัวเลขเป้าหมายอยู่ใน `docs/plan.md`

สถานะรายชิ้นอยู่ใน `docs/progress.md`

## สิ่งที่ตัดสินใจแล้ว (user 2026-12-29)

| เรื่อง | ตัดสินใจ | ผลที่ตามมา |
|---|---|---|
| ที่อยู่โค้ด | repo แยก มีแต่ Blood | ใช้ `../bruno` เป็นต้นแบบ อ่านอย่างเดียว อ้างอิง commit `820a6da8d` |
| ขอบเขต | ทำทั้งแอป | ไม่มีรุ่นย่อยที่ตัดฟีเจอร์ ขั้นใน `docs/plan.md` เป็นแค่ลำดับการสร้าง |
| ความเร็ว | รันทั้งชุดพร้อมกัน, ยิงโหลด (load test), แอปเปิดและตอบสนองทันที | ต้องวัดเทียบ Bruno 4.4.0 และ `oha` (Rust) บนเครื่องนี้ ตามข้อ 2 ใน `docs/plan.md` |
| รูปแบบไฟล์ | แบบใหม่ของเราเอง ไม่ต้องใช้กับ Bruno เดิมได้ | นำเข้า `.bru`, `.yml` และ Postman ได้ทางเดียว ไม่แก้ไฟล์ต้นทาง · บันทึกเฉพาะส่วนที่แก้ คอมเมนต์และส่วนอื่นคงเดิม |
| หน้าตา | วางผังเหมือน Bruno เดิม ใช้ธีมดำแดงของเราเอง มีโมชั่นเบา ๆ | sidebar, แท็บ, ช่อง request, ช่อง response อยู่ที่เดิม แบบอยู่ใน `docs/design/` |
| สคริปต์ | ใช้ Lua แทน JavaScript | สคริปต์ JavaScript เดิมแปลงเป็น Lua ให้ครบที่สุดตอนนำเข้า ส่วนที่แปลงไม่ได้ต้องเตือน · `expect` ใช้ `to.be.True()`, `to.Not.equal(1)` |
| ที่เก็บ Lua | ไฟล์ `.lua` ไฟล์เดียวต่อ request วางข้างกัน ชื่อเดียวกัน มีฟังก์ชันแยกตามช่วง ดู "รูปแบบไฟล์ Lua" | แอปเราต้องเปลี่ยนชื่อ ย้าย คัดลอก และลบไฟล์ `.lua` ไปพร้อม request |
| Lua ที่ใช้ร่วมกัน | `folder.lua` วางในโฟลเดอร์นั้น, `collection.lua` วางที่รากของ collection | มีแค่ `pre_request()`, `post_response()`, `tests()` เพราะ Bruno ไม่มีช่อง gRPC ในสองระดับนี้ |
| HTTPS | ใช้ TLS ของ macOS | ได้ TLS 1.2, 1.3 และ client certificate ห้ามใช้ `tls` ของ Blood กับ HTTPS |
| ข้อยกเว้นจาก Blood ล้วน | เรียก framework ของ macOS จากโค้ด Blood · ไฟล์ Objective-C เล็ก 1 ไฟล์เฉพาะ TLS ถ้าเลี่ยงไม่ได้ · shell script สร้าง `.app` · server ทดสอบ Node ของ Bruno ตอนเทสต์ | นอกจากนี้ต้องถามก่อน |
| ระบบ | macOS อย่างเดียวก่อน | ไม่ทำ Linux, Windows, WebAssembly ในรอบนี้ |
| บั๊กของ Bruno เดิม | แก้ | จดจุดที่ต่างใน `docs/differences.md` |
| Git | ออกแบบหน้าของเราเอง | สถานะ, diff, commit, push, pull |
| หน้าเอกสาร | แก้ Markdown แล้วดูผลด้านข้าง | ไม่ทำตัวแก้แบบ Word |
| ลอง Blood | ความสามารถของภาษาทุกข้อบนหน้าเว็บ ยกเว้น WebAssembly | ใช้ในจุดที่แอปต้องใช้จริง ตามตารางด้านล่าง |
| ที่รัน | check กับเทสต์บน Colab | เปลี่ยน 2027-01-01 เพราะเครื่องค้าง (เดิมรันบนเครื่องนี้) · บน Mac เหลือเทสต์ที่ต้องใช้ macOS, วัดความเร็ว และสร้าง `.app` |

### รูปแบบไฟล์ Lua

ชื่อฟังก์ชันตรงกับชื่อช่องใน `.bru` ช่วงไหนไม่ใช้ก็ไม่ต้องเขียนฟังก์ชันนั้น

| ฟังก์ชันใน `login.lua` | ช่องที่ตรงกันใน `.bru` | ทำงานเมื่อ |
|---|---|---|
| `pre_request()` | `script:pre-request` | ก่อนส่ง |
| `post_response()` | `script:post-response` | หลังได้ response |
| `tests()` | `tests` | หลัง `post_response()` |
| `before_call_start()` | `script:grpc:before-call-start` | ก่อนเริ่มเรียก gRPC |
| `before_message_send()` | `script:grpc:before-message-send` | ก่อนส่งแต่ละข้อความ gRPC |
| `after_message_receive()` | `script:grpc:after-message-receive` | หลังได้แต่ละข้อความ gRPC |
| `after_call_end()` | `script:grpc:after-call-end` | หลังจบการเรียก gRPC |

ลำดับเมื่อมีหลายระดับ ทำตาม Bruno (`mergeScripts` ใน `packages/bruno-electron/src/utils/collection.js`):

- `pre_request()`: collection → โฟลเดอร์จากนอกเข้าใน → request
- `post_response()` และ `tests()`: ย้อนลำดับ คือ request → โฟลเดอร์จากในออกนอก → collection
  ยกเว้น collection ที่ตั้ง `scripts.flow` เป็น `sequential` ใช้ลำดับเดียวกับ `pre_request()`

## ถือว่าเสร็จเมื่อ

1. ผ่านเป้าความเร็ว RAM และ CPU ทุกข้อใน `docs/plan.md` ข้อ 2 โดยมีผลวัดให้รันซ้ำได้
2. นำเข้า collection `.bru`, `.yml` ของ Bruno และไฟล์ Postman ได้ บันทึกไฟล์แบบใหม่แล้วส่วนที่ไม่ได้แก้ต้องเหมือนเดิม
3. ทุกแถวในตาราง "ความสามารถของ Bruno" ทำงานได้ ยกเว้นแถว ⛔
4. ทุกแถวในตาราง "ความสามารถของ Blood" ถูกใช้ในแอป และชี้ไฟล์ที่ใช้ได้ ยกเว้น WebAssembly
5. `blood check`, `blood lint` และ `blood test` ผ่าน
6. ใช้งานจริงได้ตามรายการใน `docs/plan.md` ข้อ 8

## ความสามารถของ Blood → ใช้ตรงไหน

เป็นแผน ปรับได้เมื่อเขียนจริง

| ความสามารถ | จุดที่จะใช้ |
|---|---|
| Native UI (`ui`, `ui.kit`) | ทุกหน้าของแอป |
| Effects (`needs` / `provide`) | แยกไฟล์ เครือข่าย และเวลาออกจากตรรกะ ให้เทสต์สลับเป็นของจำลองได้ |
| `@derive` | อ่าน/เขียน JSON ของการตั้งค่า, คำสั่ง CLI, ผลลัพธ์จาก SQL |
| Model checking (`verify`) | สถานะของ request: ว่าง → กำลังส่ง → ยกเลิก/เสร็จ และการบันทึกไฟล์ชนกับไฟล์ที่เปลี่ยนจากข้างนอก |
| Property test | อ่านไฟล์แบบใหม่แล้วเขียนกลับต้องได้ข้อมูลเดิม, การแทนค่า `{{ตัวแปร}}` |
| Refinement type | port, status code, timeout, ความกว้างของช่องในหน้าจอ |
| Concurrency (`race`, scope, ยกเลิก) | ปุ่มยกเลิก, timeout, รันทั้งชุดพร้อมกัน, ยิงโหลด |
| SIMD แบบไม่มี unsafe | ค้นข้อความใน response ขนาดใหญ่และค้นทั้ง collection |
| Borrow โดยไม่เขียน lifetime | ตัวอ่านไฟล์และตัวแสดง response ที่ไม่คัดลอกข้อมูล |
| Incremental compilation | ขั้นตอนทำงานประจำวัน (`blood check`, `blood test`) |
| WebAssembly | ไม่ทำในรอบนี้ |

## ความสามารถของ Bruno

✅ มี package ให้ใช้ · 🔨 ต้องเขียนเองด้วย Blood · ⛔ ทำไม่ได้ตอนนี้
ตรวจจากซอร์สของ Blood 0.0.26 วันที่ 2026-12-29 ยังไม่ได้ลองเขียนจริง

| ส่วน | สถานะ | ใช้อะไร / ติดอะไร |
|---|---|---|
| หน้าต่าง, แท็บ, เมนู, dialog, ธีม | ✅ | `ui`, `ui.app`, `ui.kit` |
| เลือกไฟล์, แจ้งเตือน, เก็บรหัสใน Keychain | ✅ | `ui.desktop` |
| ช่องแก้โค้ดมีสี, เลขบรรทัด, เติมคำ | 🔨 | `ui` มีช่องแก้หลายบรรทัดแต่ไม่มีสี ใช้ `syntax` ช่วยแยกสี |
| ไฟล์แบบใหม่ของเรา | 🔨 | ออกแบบในชิ้น C1 |
| นำเข้า `.bru` | 🔨 | เขียนตัวอ่านตาม `packages/bruno-lang/v2` |
| นำเข้า `.yml` (OpenCollection) | ✅ + 🔨 | `yaml` อ่านได้อย่างเดียว ส่วนแปลงเป็นข้อมูลของเราเขียนเอง |
| ดูการเปลี่ยนของไฟล์ | ✅ | `watch` |
| ส่ง HTTP/1.1, HTTP/2, cookie, redirect, คลายบีบอัด | ✅ + 🔨 | client สำเร็จรูปของ `http` ผูกกับ TLS ของ Blood จึงเขียนตัวส่งเองบน TLS ของ macOS |
| ยิงโหลด (Bruno ไม่มี) | 🔨 | ใช้เครื่องยนต์เดียวกับตัวส่ง |
| WebSocket | ✅ + 🔨 | ใช้ส่วนแปลข้อความของ `http` ต่อสายเอง |
| gRPC | ✅ + 🔨 | ใช้ส่วนแปลข้อความของ `grpc` ช่องทางส่ง, อ่าน `.proto` ตอนรัน และ reflection เขียนเอง |
| GraphQL (ช่อง query, schema, เอกสาร) | 🔨 | ส่งผ่าน `http` ส่วนอ่าน schema เขียนเอง |
| Auth: basic, bearer, API key, WSSE, digest, AWS v4, OAuth1, Akamai | 🔨 | hash และ HMAC มีใน `std.crypto` |
| Auth: OAuth2 | 🔨 | เปิดเบราว์เซอร์ของเครื่อง แล้วรับคำตอบกลับที่ localhost |
| Auth: NTLM | 🔨 | Blood ไม่มี MD4 ต้องเขียนเอง |
| Proxy (HTTP, SOCKS) | 🔨 | `http` ไม่มี proxy ฝั่ง client |
| Proxy แบบไฟล์ PAC | ยังไม่รู้ | ไฟล์ PAC เป็น JavaScript ลองให้ macOS แปลในชิ้น S6 |
| Client certificate, TLS 1.2, ปิดการตรวจ certificate | 🔨 | ใช้ TLS ของ macOS พิสูจน์ในชิ้น S1 |
| ตัวแปร, environment, ค่าลับ, prompt | 🔨 | ตาม `packages/bruno-common` |
| สคริปต์, เทสต์ (`bru`, `req`, `res`, `expect`) | ✅ + 🔨 | `lua` เป็นตัวรัน ส่วนคำสั่งของ Bruno เขียนเอง |
| Assertion, ดึงค่าจาก response | 🔨 | |
| รันทั้ง collection, รายงาน JSON / JUnit / HTML | 🔨 | |
| แสดง response: JSON, XML, รูป, hex, timeline | ✅ + 🔨 | `std.json`, `xml`, `image` หน้าจอเขียนเอง |
| แสดง response แบบ HTML เป็นหน้าเว็บ | ⛔ | ไม่มี webview แสดงเป็นโค้ดหรือเปิดในเบราว์เซอร์แทน |
| แสดง response แบบ PDF | ⛔ | `pdf` อ่านข้อความได้ แต่วาดหน้าไม่ได้ |
| นำเข้า Postman, Insomnia, OpenAPI, WSDL · ส่งออก Postman, OpenAPI | 🔨 | อ่านไฟล์ด้วย `std.json`, `yaml`, `xml` แปลงตาม `packages/bruno-converters` |
| Sync กับ OpenAPI, เทียบความต่าง | 🔨 | `diff` |
| Mock server | ✅ | `http` ฝั่ง server |
| Git: สถานะ, diff, ประวัติ | ✅ | `git` อ่านอย่างเดียว |
| Git: clone, commit, push, pull | 🔨 | เรียกคำสั่ง `git` ของเครื่อง |
| Terminal ในแอป | ✅ | `ui.terminal` |
| เอกสาร Markdown | 🔨 | `md` แปลงเป็น HTML หรือ terminal ส่วนวาดในหน้าต่างเขียนเอง |
| สร้างโค้ดตัวอย่าง (curl, Python ฯลฯ) | 🔨 | |
| ฐานข้อมูลในเครื่อง, ค้นทั้งแอป | ✅ | `sql` + `sql.sqlite`, `fuzzy` |
| ผู้ช่วย AI | 🔨 | ส่งผ่าน `http` |
| Collection App (HTML/JavaScript ในแอป) | ⛔ | ต้องมี webview และ JavaScript |
| CLI (`bru run`, `import`, `docs`) | 🔨 | `cli` ใน `std` |

## ความเสี่ยง

- Blood เปิดตัว 2026-12-12 ยังเป็น pre-alpha และแก้แบบเข้ากันไม่ได้ทุกไม่กี่วัน จึงปักรุ่นไว้ที่ 0.0.26
- ห้ามใช้รหัสหรือ token จริงจนกว่าจะผ่านด่านความปลอดภัยใน M3 ของ `docs/plan.md` · crypto ของ Blood ยังไม่ผ่านการตรวจความปลอดภัย
- ต้นแบบใหญ่ราว 320,000 บรรทัด ไม่รวมเทสต์ เป็นหน้า UI ราว 207,000 บรรทัด
- ถ้าเปลี่ยนชื่อ ย้าย หรือลบ request จากนอกแอป ไฟล์ `.lua` จะค้างอยู่ที่เดิม แอปเราต้องแจ้งเมื่อเจอไฟล์ `.lua` ที่ไม่มี request คู่กัน
- "Bruno" เป็นเครื่องหมายการค้า ถ้าจะเผยแพร่ตัวแอปต้องเปลี่ยนชื่อ
