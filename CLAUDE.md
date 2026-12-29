# bruno-blood

เขียนแอป Bruno (API client) ใหม่ทั้งแอปด้วยภาษา [Blood](https://blood-lang.org/) รวม UI แบบ native · รุ่นที่ปักไว้: **0.0.26**

- เป้าหมายและขอบเขต: `docs/goals.md` · แผน ชิ้นงาน และสิ่งที่ตัดสินใจแล้ว: `docs/plan.md` อ่านก่อนเริ่มงานทุกครั้ง
- ต้นแบบอยู่ที่ `/Volumes/SSD1TB/program-files/ME/bruno` อ่านอย่างเดียว ห้ามแก้ · แผนที่ของต้นแบบ: `.claude/reference/architecture.md` ใน repo นั้น
- **สงสัยตรงไหนให้ถาม user ห้ามเดา** (user 2026-12-29)
- **Blood ล้วน**: ไม่เพิ่ม JavaScript, C หรือ webview เข้ามาในโค้ดของเรา ถ้าติดจริงให้ถามก่อน · ข้อยกเว้น 4 ข้อที่ user อนุญาตแล้วอยู่ใน `docs/plan.md` ข้อ 3
- **งาน Blood (check, test, build) รันบนเครื่องนี้ ไม่ใช้ Colab** (user 2026-12-29) เป็นข้อยกเว้นจากกฎ global · ยังรันเฉพาะส่วนที่แก้
- TLS และ crypto ยังไม่ผ่านการตรวจความปลอดภัย ห้ามทดสอบด้วยรหัส, token หรือข้อมูลจริง

## Commands

`blood` ไม่ได้อยู่ใน PATH ใช้ `~/.blood/bin/blood` มันสลับไปใช้รุ่นที่ปักไว้ใน `package.blood` เอง

- ระหว่างแก้: `~/.blood/bin/blood test <ไฟล์ที่แก้>`
- ก่อนจบงาน: `~/.blood/bin/blood check` แล้ว `~/.blood/bin/blood lint`
- เปิดแอป: `~/.blood/bin/blood run` · build: `~/.blood/bin/blood build`
- เพิ่ม package: `~/.blood/bin/blood pkg add <ชื่อ>` · เครื่องใหม่สั่ง `~/.blood/bin/blood pkg fetch` ก่อน build

ก่อนสร้างไฟล์ใหม่ อ่าน `.claude/rules/structure.md` · ก่อนเพิ่ม package หรือแก้งานข้าม package อ่าน `.claude/reference/architecture.md`

@.claude/knowledge/MAP.md
