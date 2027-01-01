# bruno-blood

เขียนแอป Bruno (API client) ใหม่ทั้งแอปด้วยภาษา [Blood](https://blood-lang.org/) รวม UI แบบ native · รุ่นที่ปักไว้: **0.0.26**

- เป้าหมายและขอบเขต: `docs/goals.md` · แผน ชิ้นงาน และสิ่งที่ตัดสินใจแล้ว: `docs/plan.md` อ่านก่อนเริ่มงานทุกครั้ง
- งานที่เหลือและสถานะ: `docs/tasks/README.md` · เครื่องใหม่สั่ง `tools/setup.sh` ก่อน · กฎฉบับที่ agent ทุกตัวใช้ร่วมกัน: `AGENTS.md`
- ต้นแบบอยู่ที่ `tools/where.sh bruno` (ข้าง ๆ repo นี้) อ่านอย่างเดียว ห้ามแก้ · แผนที่ของต้นแบบ: `.claude/reference/architecture.md` ใน repo นั้น
- **สงสัยตรงไหนให้ถาม user ห้ามเดา** (user 2026-12-29)
- **Blood ล้วน**: ไม่เพิ่ม JavaScript, C หรือ webview เข้ามาในโค้ดของเรา ถ้าติดจริงให้ถามก่อน · ข้อยกเว้น 4 ข้อที่ user อนุญาตแล้วอยู่ใน `docs/plan.md` ข้อ 3
- **check และเทสต์รันบน Colab ด้วย `tools/colab.sh`** เพราะเครื่องค้าง (user 2027-01-01 แทนที่คำสั่งเดิมของ 2026-12-29) · บน Mac รันเฉพาะ `pkg/mac`, TLS จริง, การวัดความเร็ว และ build `.app` · รันเฉพาะส่วนที่แก้
- TLS และ crypto ยังไม่ผ่านการตรวจความปลอดภัย ห้ามทดสอบด้วยรหัส, token หรือข้อมูลจริง

## Commands

บน Mac ใช้ `tools/blood.sh` ทางเดียว ห้ามเรียก `blood` ตรง ๆ มันถือคิวเดียวของทั้งเครื่องและจำกัด RAM ให้ · ออกด้วย 75 = คิวไม่ว่าง ไม่ใช่เทสต์ไม่ผ่าน

- ระหว่างแก้: `tools/colab.sh test <ไฟล์ที่แก้>` · ต้องใช้ macOS: `tools/blood.sh test <ไฟล์>`
- ก่อนจบงาน: `tools/colab.sh check` แล้ว `python3 tools/calls.py` ต้องจบด้วย `[]`
- เปิดโปรแกรม: `tools/blood.sh run cli.main` · build: `tools/blood.sh build cli.main -o build/bru`
- วัดความเร็ว: `tools/queue.sh <คำสั่ง>` เพื่อไม่ให้มีใคร compile ซ้อน
- เพิ่ม package: `tools/blood.sh pkg add <ชื่อ>` ในโฟลเดอร์ของ package นั้น · เครื่องใหม่สั่ง `tools/blood.sh pkg fetch` ก่อน build
- ซอร์สของ Blood รุ่นที่ปักไว้: `tools/where.sh blood` อ่านอย่างเดียว

ก่อนสร้างไฟล์ใหม่ อ่าน `.claude/rules/structure.md` · ก่อนเพิ่ม package หรือแก้งานข้าม package อ่าน `.claude/reference/architecture.md`

@.claude/knowledge/MAP.md
