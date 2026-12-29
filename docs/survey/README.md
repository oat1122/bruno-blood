# ผลสำรวจต้นแบบ (2026-12-29)

agent 8 ตัวอ่านโค้ด Bruno commit `820a6da8d` และ Blood 0.0.26 แล้วเขียนไว้ **อ่านอย่างเดียว ไม่มีข้อไหนผ่านการรันจริง**

| ไฟล์ | เรื่อง |
|---|---|
| `01-formats.md` | `.bru`, `.yml`, ชนิดข้อมูลกลาง |
| `02-request-engine.md` | ส่ง request, auth, proxy, cookie |
| `03-scripting-cli.md` | สคริปต์, assertion, runner, CLI |
| `04-ui-shell.md` | โครงแอป, sidebar, แท็บ, ธีม, ปุ่มลัด |
| `05-ui-request-response.md` | หน้าจอ request/response, ช่องแก้โค้ด |
| `06-app-services.md` | ไฟล์, workspace, ค่าลับ, ค้นหา, Git, AI |
| `07-import-openapi-mock.md` | นำเข้า/ส่งออก, OpenAPI, mock server |
| `08-blood-readiness.md` | Blood ทำอะไรได้ และ TLS ของ macOS |

- เมื่อไฟล์พวกนี้ขัดกับ `docs/goals.md` หรือ `docs/plan.md` ให้ยึดสองไฟล์นั้น หัวข้อ "คำถามถึง user" ตอบแล้วทั้งหมดใน `plan.md` ข้อ 2
- เขียนก่อน user เลือกใช้ TLS ของ macOS ข้อที่บอกว่า TLS 1.2, client certificate หรือปิดการตรวจ certificate "ทำไม่ได้" จึงใช้ไม่ได้แล้ว
- รหัสชิ้นงานในไฟล์ (F1, E5, P3, U03, W2) เป็นรหัสเดิมของแต่ละไฟล์ รหัสที่ใช้ทำงานจริงอยู่ใน `plan.md`
- ซอร์ส Blood ที่อ้าง `pkg/…` `std/…` อยู่ที่ `/Volumes/SSD1TB/caches/blood-src/v0.0.26/` ชิ้น K0 เป็นคนดึงมา
