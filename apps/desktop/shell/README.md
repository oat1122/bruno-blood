# หน้าต่างหลัก

ประกอบหน้าย่อยทุกหน้าเข้าเป็นหน้าต่างเดียว และเป็นที่เดียวที่รู้ว่าแท็บไหนเปิดอยู่ ไฟล์ไหนกำลังบันทึก และ request ไหนกำลังส่ง

## หนึ่งรอบของหน้าต่าง

`main.blood` วน `turn()` จนกว่าจะปิด ตอนไม่มีอะไรเปลี่ยนไม่มีเฟรมใหม่

1. `turn` รับปุ่มและเมาส์ ส่งเป็น `Msg` เข้า `on` แล้ววาดด้วย `draw`
2. ช่องแก้โค้ดรับตัวอักษรตอนท้ายรอบ (`follow_editors`) คำสั่งที่ตามหลังการพิมพ์ในรอบเดียวกันจึงรอใน `held` ก่อน ดู [held.blood](held.blood)
3. `jobs()` คืนงานที่ต้องทำนอกหน้าต่าง `main.blood` ส่งให้ worker ซึ่งเรียก `perform`
4. ผลกลับมาเป็น `Msg.Complete` โดย worker เขียนไบต์ `1` ลงท่อปลุก แถบเมนูใช้ท่อเดียวกัน ไบต์อื่นคือคำสั่ง ดู [bar.blood](bar.blood)

ห้ามอ่านดิสก์ ห้ามรอ และห้ามเรียกเครือข่ายใน `on` กับ `draw`

## ไฟล์

| เรื่อง | ไฟล์ |
|---|---|
| ข้อมูลทั้งหมดของหน้าต่าง และ `Msg` | [state.blood](state.blood) |
| รับ `Msg`, ถามก่อนทิ้งงาน | [update.blood](update.blood) |
| วาด | [view.blood](view.blood), [frame.blood](frame.blood) |
| เชื่อมกับ `ui`, เวลาของโมชั่น, รูปเคอร์เซอร์ | [host.blood](host.blood) |
| เปิด บันทึก และจัดไฟล์ | [documents.blood](documents.blood), [jobs.blood](jobs.blood) |
| ไฟล์ที่ถูกแก้จากนอกแอป | [outside.blood](outside.blood) |
| ส่งและรับผล | [sender.blood](sender.blood), [route.blood](route.blood) |
| ตรวจ assertion และเก็บตัวแปรจากคำตอบ | [checking.blood](checking.blood) |
| วางคำสั่ง cURL ในช่อง URL | [pasting.blood](pasting.blood) |
| ถามค่าก่อนส่ง (`{{?ชื่อ}}`) | [asking.blood](asking.blood) |
| เปิดหน้ายิงโหลด และเตรียม request ให้มัน | [load.blood](load.blood), [../load/](../load/) |
| หน้าตั้งค่า และการบันทึกเอง | [settings.blood](settings.blood) |
| เมนู: คลิกขวาและรายการเลือก, แถบเมนูของ macOS | [menu.blood](menu.blood), [bar.blood](bar.blood) |
| ปุ่มลัด | [shortcuts.blood](shortcuts.blood) |
| วัดเวลา RAM และ CPU (`--measure`) | [measure.blood](measure.blood) |

## กฎที่ต้องรักษา

- งานที่ user แก้ไว้ต้องไม่หายเงียบ: ทุกทางที่ปิดหรือแทนที่ต้องผ่าน `guard_close` และการเปลี่ยนจากนอกแอปต้องผ่าน `outside.blood`
- การเปลี่ยนต้นไม้ไฟล์ทำทีละอย่าง ที่มาระหว่างนั้นรอใน `waiting`
- ผลที่กลับมาช้าต้องเทียบเลขรอบก่อนใช้ (`revision`, `load_revision`, `run` ของแท็บ)
- ผลตรวจของคำตอบใช้ได้เมื่อ `run` ใหม่กว่า `settled` ของแท็บเท่านั้น กดยกเลิกหรือปิดแท็บแล้วตัวแปรต้องไม่เปลี่ยน
- การบันทึกเองหยุดรอระหว่างที่มีคำถามบนจอ และเลื่อนเวลาออกทุกครั้งที่แก้ต่อ
- `Cmds.scope` ของ Blood 0.0.26 ใช้กับ `Msg` ที่ถือข้อความไม่ได้ ใช้ `scoped` ใน `update.blood` แทน
