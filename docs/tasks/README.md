# งานที่เหลือ

ใบงานเขียนเป็นภาษาอังกฤษเพื่อให้โมเดลอ่านตรงกันทุกตัว · ในใบงาน `$BRUNO` = `tools/where.sh bruno`, `$BLOOD_SOURCE` = `tools/where.sh blood`
ทำชิ้นถัดไปด้วยสกิล `next-task` · เปลี่ยนสถานะในตารางนี้ทุกครั้งที่เริ่มและจบ

สถานะ: ยังไม่เริ่ม → กำลังเขียน → เขียนแล้ว รอตรวจ → เสร็จ

## งานเขียน

| ลำดับ | ใบงาน | เรื่อง | สถานะ |
|---|---|---|---|
| 1 | [scratch](scratch.md) · [บันทึกการออกแบบ](notes/scratch.md) | request ที่ยังไม่มีที่เก็บ และตัวอย่างในหน้าเริ่มต้น | เสร็จ · Gemini เขียน Claude ตรวจ |
| 2 | [tables](tables.md) | ตาราง ช่องกรอก และไฟล์ของ request | เสร็จ · Gemini เขียน Claude ตรวจ |
| 3 | [tree](tree.md) | คัดลอก เลือกหลายแถว และลากข้าม collection | เสร็จ · Gemini เขียน Claude ตรวจ |
| 4 | [envs](envs.md) | หน้า environment และไฟล์ `.env` | เสร็จ · Gemini เขียน Claude ตรวจ |
| 5 | [signin](signin.md) | token, auth ที่รับมาจากโฟลเดอร์ และ certificate | เสร็จ · Gemini เขียน Claude ตรวจ |
| 6 | [closing](closing.md) | ปิดแท็บ บันทึกอัตโนมัติ และเส้นแบ่งหน้าจอ | เสร็จ · Gemini เขียน Claude ตรวจ |
| 7 | [spaces](spaces.md) | workspace หลายอัน และค้นหาข้าม collection | เสร็จ · Gemini เขียน Claude ตรวจ |
| 8 | [writing](writing.md) | ช่องแก้โค้ด | เสร็จ · Gemini เขียน Claude ตรวจ |
| 9 | [runs](runs.md) | หน้ารันทั้งชุดและ tag · แสดงเหตุที่ request ต้องรอด้วย (`runner.batch.outlook`, `Event.Waiting`) | เสร็จ · Gemini เขียน Claude ตรวจ |
| 10 | [wires](wires.md) | ส่วนที่เหลือของ GraphQL, gRPC และ OpenAPI | เสร็จ · Gemini เขียน Claude ตรวจ |
| 11 | [system](system.md) | เมนู การตั้งค่า และการเปิดแอป | เสร็จ · Gemini เขียน Claude ตรวจ |
| 12 | [helper](helper.md) | ผู้ช่วย AI หลายผู้ให้บริการ | เสร็จ · Gemini เขียน Claude ตรวจ |
| 13 | [grpcscript](grpcscript.md) | สคริปต์ของ gRPC (X15) | เสร็จ · Gemini เขียน Claude ตรวจ |
| 14 | [libscripted](libscripted.md) | ตัวแปลง JavaScript ใช้ไลบรารีที่มีแล้ว | เสร็จ · Gemini เขียน Claude ตรวจ |
| 15 | [wire](wire.md) | เทียบไบต์ที่ส่งออกกับ Bruno (B11) | เสร็จ · Gemini เขียน Claude ตรวจ |
| 16 | [copilot](copilot.md) | GitHub Copilot (X17) · ใช้ผ่าน GitHub CLI ได้แล้ว ปุ่มเข้าสู่ระบบด้วย GitHub รอ user ลงทะเบียน OAuth app | เสร็จ · Gemini เขียน Claude ตรวจ |
| 17 | [docsync](docsync.md) | เทียบเอกสารกับโค้ดจริงหลังรวมใบอื่นครบ | รอใบอื่น |

## งานตรวจ

โค้ดเหล่านี้อยู่ใน `main` แล้วแต่ยังไม่มีใครตรวจข้ามโมเดล ใบตรวจอยู่ใน `review/` ใบงานเดิมของผู้เขียนอยู่ใน `done/` · ใช้สกิล `review-task`

| ใบตรวจ | เรื่อง | ผล |
|---|---|---|
| [aisafer](review/aisafer.md) | AI: สิ่งที่ออกจากเครื่อง และการซ่อนค่าลับ | Claude ตรวจแล้ว ใช้ได้ |
| [git4r](review/git4r.md) | Git | Gemini ตรวจแล้ว · พบ 10 ข้อ (รหัสผ่านในที่อยู่แบบอีเมล 3, โปรแกรมที่รันโดยไม่ถาม 3, ชื่อพิเศษ 3, ไฟล์ index 1) แก้ครบแล้ว |
| [ntlmr](review/ntlmr.md) | NTLM | Claude ตรวจแล้ว ใช้ได้ · ผูกบัญชีกับ connection ด้วย hash จึงไม่ใช้ข้ามบัญชี |
| [h2r2](review/h2r2.md) | HTTP/2 | Gemini ตรวจแล้ว · พบ 11 ข้อ แก้แล้ว 9 (สถานะเกิน 599, `204` ที่ชี้ตารางหัวข้อ, ค่าลับสั้น ๆ ของ OAuth2, log ของรอบที่สอง) · 2 ข้อคงไว้เพราะเป็นกติกาที่จดไว้ใน `pkg/net/h2/README.md` |
| [foundr](review/foundr.md) | สคริปต์กับ Bruno ให้ผลตรงกัน (D18) | Claude ตรวจแล้ว ใช้ได้ |
| [workspacer](review/workspacer.md) | workspace | ยังไม่ตรวจ |
| [importr](review/importr.md) · [postmanr](review/postmanr.md) · [cliimportr](review/cliimportr.md) | นำเข้าและส่งออก | Claude ตรวจแล้ว ใช้ได้ ทั้งสามใบ (รวมตัวเขียน OpenAPI และ Postman) |
| [pagesr3](review/pagesr3.md) | หน้า gRPC, terminal | Claude ตรวจแล้ว ใช้ได้ |
| [specr](review/specr.md) · [varcardr](review/varcardr.md) | หน้า OpenAPI, การ์ดตัวแปร | ยังไม่ตรวจ |
| [aipager](review/aipager.md) | หน้าผู้ช่วย AI | Claude ตรวจแล้ว · พบงานที่ค้างคิวหายระหว่างรอผู้ใช้ยืนยัน แก้แล้ว |
| [smallr](review/smallr.md) | การแก้เล็ก ๆ 3 จุด | ยังไม่ตรวจ |
| [signr](review/signr.md) · [writersr](review/writersr.md) · [oldimportr](review/oldimportr.md) · [panelsr](review/panelsr.md) | ส่วนเก่าที่ Claude เขียนและยังไม่มีโมเดลอื่นตรวจ: การเซ็นและ proxy · โค้ดตัวอย่าง รายงาน และการจัดรูป · นำเข้า WSDL กับ Insomnia และการเขียนหลายไฟล์ · Devtools เอกสาร mock ตัวแปร | ยังไม่ตรวจ |
| [oldestr](review/oldestr.md) | ตัวอ่าน JavaScript, เมนูกับ `.app`, ปุ่มลัด, นำเข้าและส่งออกทีละไฟล์ (J1, U23, U18, W10) | ยังไม่ตรวจ |
| [secrets](review/secrets.md) · [hunt](review/hunt.md) | ทั้งแอป: ค่าลับและสิ่งที่มาจากข้างนอก · ล่าบั๊กตามคู่มือ | ยังไม่ตรวจ |
| ไม่มีใบ: [after](notes/after.md), [viewer](notes/viewer.md), [netgaps](notes/netgaps.md) | รันพร้อมกันแบบรู้ว่าใครรอใคร, หน้าผลลัพธ์, ช่องว่างของเครือข่าย | Claude ตรวจแล้ว ใช้ได้ |

## branch อื่นที่เก็บไว้อ่าน

- `feat/s1-a` ถึง `feat/s8`: โค้ดทดลองที่ใบงานอ้างถึง
- `archive/leftovers`: เทสต์ที่ผู้ตรวจเขียนค้างไว้และยังไม่ได้ commit · `archive/reference-generators`: สคริปต์ที่เก็บคำตอบอ้างอิงจาก Bruno

## ก่อนส่งมอบ

1. วัดความเร็วของ D20 ก่อนและหลัง (คำสั่งท้าย [after](notes/after.md))
2. ตรวจความปลอดภัยทั้งแอป: ค่าลับ, สคริปต์, ไฟล์นำเข้า, TLS
3. วัด V1–V9 ใหม่บนเครื่องที่ว่าง และเปิดแอปค้าง 8 ชั่วโมงกับส่ง 10,000 request
4. ใช้งานจริงครบ 14 ข้อใน `docs/plan.md` แล้วล่าบั๊ก
5. คู่มือผู้ใช้ และไฟล์ `.app` ที่ส่งมอบ
