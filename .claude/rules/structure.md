# โครงสร้าง

รายละเอียด เส้นทางข้อมูล และ "เพิ่มของใหม่ทำที่ไหน" อยู่ใน `.claude/reference/architecture.md` อ่านก่อนเพิ่ม package หรือแก้งานข้าม package

| ที่ | มีอะไร |
|---|---|
| `apps/desktop/<หน้าจอ>/` | หน้าจอ หนึ่งโฟลเดอร์ต่อหนึ่งหน้า ชื่อตรงกับโดเมนใน `pkg/` |
| `apps/cli/<คำสั่ง>/` | อ่าน option และพิมพ์ผลเท่านั้น |
| `pkg/model/` | ชนิดข้อมูลกลาง · `contract/` service ที่ใช้ข้าม package |
| `pkg/net/` · `pkg/request/` | การเชื่อมต่อ · เตรียมและส่งหนึ่ง request |
| `pkg/script/` · `pkg/runner/` | Lua และ assertion · รันทั้งชุด รายงาน ยิงโหลด |
| `pkg/collection/` · `pkg/store/` | ไฟล์ของผู้ใช้ · ข้อมูลของแอป ค่าลับ ประวัติ |
| `pkg/convert/` | แปลงรูปแบบอื่น, JavaScript เป็น Lua, โค้ดตัวอย่าง |
| `pkg/mock/` · `pkg/ai/` | mock server · ผู้ช่วย AI |
| `pkg/widget/` | ชิ้นส่วนหน้าจอและช่องแก้โค้ด ไม่รู้จัก Bruno |
| `pkg/mac/` | ทุกอย่างที่เรียก framework ของ macOS |
| `bench/` · `compat/` · `tools/` | วัดความเร็ว · เทียบกับ Bruno · สคริปต์ |
| `docs/tasks/` | ใบงานที่เหลือ ใบตรวจ และสถานะ |
| `.agents/skills/` | ขั้นตอนทำงานที่ Antigravity โหลดเอง |

## กฎ

- โฟลเดอร์ = namespace: `pkg/net/h1/` = `net.h1` · ลึกไม่เกิน 3 ชั้นใต้ package
- เรียกได้เฉพาะ package ที่อยู่ใน `deps` ห้ามเพิ่ม `deps` ให้ย้อนชั้นเพื่อให้ผ่าน ให้ประกาศ service ใน `model/contract/` แทน
- `model` `convert` `script` ห้ามมี `needs` ของไฟล์หรือเครือข่าย · `apps/desktop` มีได้เฉพาะ `main.blood` (`blood check` ไม่จับให้)
- หน้าจอทุกหน้าใช้ `state.blood` `view.blood` `update.blood` + `update_tests.blood`
- เทสต์อยู่ข้างไฟล์ ชื่อ `*_tests.blood` · เทสต์ที่เทียบกับ Bruno อยู่ `compat/`
- ห้ามโฟลเดอร์เปล่า และห้ามชื่อ `util` `helper` `common` `misc` · ของที่ใช้ร่วมกันลงไปอยู่ชั้นล่างสุดที่ทุกคนเรียกได้

ที่รากมีได้เฉพาะ `workspace.blood` `package.lock` `blood-lint.json` ไฟล์ตั้งค่าของ Git และเอกสารของ agent · เพิ่ม package แล้วแก้ตารางนี้กับ `architecture.md` ใน commit เดียวกัน

| ✅ | ❌ |
|---|---|
| `pkg/request/auth/basic/digest.blood` | `pkg/request/auth/auth_digest_service.blood` |
| `pkg/request/auth/basic/digest_tests.blood` | `tests/auth/digest.blood` |
| `apps/desktop/response/body/view.blood` | `apps/desktop/components/ResponseBodyView.blood` |
