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
| เปิดและบันทึก | [documents.blood](documents.blood), [jobs.blood](jobs.blood) |
| เปลี่ยนต้นไม้ไฟล์ | [tree.blood](tree.blood) |
| สิ่งที่ user สั่งไว้ระหว่างที่ดิสก์ยังทำงาน | [order.blood](order.blood) |
| ไฟล์ที่ถูกแก้จากนอกแอป | [outside.blood](outside.blood) |
| ส่งและรับผล | [sender.blood](sender.blood), [route.blood](route.blood) |
| รันสคริปต์ก่อนและหลังส่ง ตรวจ assertion และเก็บตัวแปรจากคำตอบ (บน worker) | [playing.blood](playing.blood) |
| คำตอบที่มีค่าลับ กับสคริปต์ที่ยังไม่ได้เชื่อถือ | [blind.blood](../../../pkg/runner/pipeline/blind.blood) ใช้ร่วมกับการรันทั้งโฟลเดอร์และ CLI |
| หน้าต่างรับหรือทิ้งผลของสคริปต์ | [checking.blood](checking.blood) |
| ค่าที่สคริปต์ให้ environment กับ collection และค่าของใครชนะ | [ahead.blood](ahead.blood) |
| environment ที่ใช้อยู่ ของ collection และของ workspace | [shelves.blood](shelves.blood), [environments.blood](environments.blood) |
| สลับ collection โดยจำแท็บและ environment ที่ค้างไว้ | [collections.blood](collections.blood) |
| ค้นหาทั้ง collection (⌘K) | [search.blood](search.blood), [../search/](../search/) |
| วางคำสั่ง cURL ในช่อง URL | [pasting.blood](pasting.blood) |
| ถามค่าก่อนส่ง (`{{?ชื่อ}}`) | [asking.blood](asking.blood) |
| เปิดหน้ายิงโหลด และเตรียม request ให้มัน | [load.blood](load.blood), [../load/](../load/) |
| หน้าตั้งค่า และการบันทึกเอง | [settings.blood](settings.blood) |
| เมนูคลิกขวาและรายการเลือก | [menu.blood](menu.blood) |
| แถบเมนูของ macOS และสิ่งที่แต่ละคำสั่งทำ (`choose`) | [bar.blood](bar.blood) |
| ปุ่มลัดเมื่อไม่มีแถบเมนู | [shortcuts.blood](shortcuts.blood) |
| ตารางคำสั่งกับปุ่มตั้งต้น และปุ่มที่ user เลือกเอง | [../shortcut/](../shortcut/) |
| วัดเวลา RAM และ CPU (`--measure`) | [measure.blood](measure.blood) |

## กฎที่ต้องรักษา

- งานที่ user แก้ไว้ต้องไม่หายเงียบ: ทุกทางที่ปิดหรือแทนที่ต้องผ่าน `guard_close` และการเปลี่ยนจากนอกแอปต้องผ่าน `outside.blood`
  คำตอบว่าทิ้งหรือลบนับแค่สิ่งที่มีอยู่ตอนตอบ (`let_go`) ที่ทำต่อจากนั้นต้องยังอยู่ แม้ดิสก์ยังทำงานไม่เสร็จ
- งานที่เขียนไฟล์หรือ Keychain ของ collection ต้องผ่าน `write` ซึ่งนับไว้ใน `writing` ระหว่างนั้นการบันทึก ส่ง รัน และเปลี่ยนต้นไม้ที่สั่งเพิ่มรอตามลำดับใน `wishes`
- การบันทึกที่ user สั่งเองใช้เนื้อหา ณ ตอนกด (`Draft`) ที่พิมพ์ต่อจากนั้นไม่ติดไปด้วย และมีแต่ user ที่ยกเลิกได้
- request ที่ส่งต้องได้ชื่อกับรหัสชุดเดียวกัน จึงเตรียมหลังงานเขียนก่อนหน้าเสร็จ และถือรหัสไปเอง (`Catalog.equip`) ค่าที่อ่านไม่ได้ตอนนั้นห้ามอ่านใหม่ทีหลัง (`Job.sealed`)
- ผลที่กลับมาช้าต้องเทียบเลขรอบก่อนใช้ (`revision`, `load_revision`, `run` ของแท็บ)
- ผลตรวจของคำตอบใช้ได้เมื่อ `run` ใหม่กว่า `settled` ของแท็บเท่านั้น ทุกทางที่หยุด ส่งใหม่ หรือปิดแท็บผ่าน `end_scripts` ซึ่งหยุดสคริปต์ของ send เดิม แล้วตัวแปร คำตอบ และไฟล์ต้องไม่เปลี่ยนเพราะมันอีก
- เลขรอบมาจาก `s.ids` ตัวเดียว ทุกทางที่รับ environment หรือ collection ใหม่จากคนหรือจากดิสก์เรียก `overrule` ซึ่งจำเลขไว้ต่อแถว ค่าจากสคริปต์ที่เริ่มก่อนเลขนั้นถูกทิ้ง และค่าผูกกับ id ของ environment ไม่ใช่ชื่อ
  send ที่รอใน `wishes` ออกไปพร้อมตัวแปรชุดใหม่ จึงนับจาก `Run.since` แต่ `run` คงเดิม เพราะงานอื่นของแท็บอ้างเลขนั้นอยู่
- การบันทึกเองหยุดรอระหว่างที่มีคำถามบนจอ และเลื่อนเวลาออกทุกครั้งที่แก้ต่อ
- ปุ่มลัดใหม่เพิ่มที่ `ROWS` ใน `../shortcut/command.blood` แล้วใส่ในเมนูที่ `menus` กับ `choose` ห้ามผูกปุ่ม ⌘ ไว้ในหน้าย่อย เพราะแป้นไทยส่งตัวอักษรไทยมาให้หน้าต่าง มีแต่แถบเมนูที่ได้ตัวละติน
- ระหว่างที่หน้าตั้งค่ารอปุ่มใหม่ แถบเมนูต้องไม่มีปุ่มเลย ไม่อย่างนั้นคำสั่งเดิมจะทำงานแทน
- `Cmds.scope` ของ Blood 0.0.26 ใช้กับ `Msg` ที่ถือข้อความไม่ได้ ใช้ `scoped` ใน `update.blood` แทน
