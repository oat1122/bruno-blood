---
paths:
  - "**/*.blood"
  - "**/blood-lint.json"
---
# Blood 0.0.26 — ตรวจ 2026-12-29 จาก `blood guide` ของตัวที่ติดตั้ง

ภาษา pre-alpha ของใหม่กว่าความรู้ของโมเดล · ไม่แน่ใจ syntax → `~/.blood/bin/blood guide <หัวข้อ>` ห้ามเดาจาก Rust/Go/Swift
หัวข้อที่ใช้บ่อย: `language` `ownership` `effects` `ui` `testing` `concurrency` `packages` `traps` `std` (ดูทั้งหมด: `guide list`)
เปลี่ยนรุ่นที่ปักไว้ต้องถามผู้ใช้ก่อน แล้วทำตาม `blood rewrite --to <รุ่น>` ใน release note

## ก่อนเขียนเอง
- ดู `blood guide packages` ก่อนว่ามี package ของ Blood แล้วหรือยัง ตารางใน `docs/goals.md` บอกตัวที่เกี่ยวกับแอปนี้
- package ใหม่เพิ่มด้วย `blood pkg add` เท่านั้น มันบอก `caps` และ `grants` ที่ต้องใส่ให้

## จุดที่เขียนผิดบ่อย
- ไม่ใส่ `pub`/`priv` = public → ของใช้ภายในใส่ `priv` · ไม่มี `;` ท้ายบรรทัด · ไม่มี `/* */`
- `let i: u64 = 0` แก้ค่าได้เลย ไม่มี `let mut` · แปลงชนิดด้วย `x.to_u64()` ไม่มี `as`
- `v[i]` เกินขอบแล้วโปรแกรมดับ → ค่าจากไฟล์หรือเครือข่ายใช้ `get_view(i)`
- ต่อข้อความด้วย `"$a ${b.c}"` ไม่มี `+`
- `fn f() -> T needs { S } fails { E }` ส่ง error ต่อด้วย `?` · ค่าแทนด้วย `??` · `let .Some(v) = x else { return }`
- ส่งค่าแบบแก้ได้/ย้ายต้องเขียนที่จุดเรียก: `f(mut x)`, `f(move x)`
- ไม่มี import → เขียน path เต็ม `std.json.decode` · ไม่มี `dyn` → ใช้ `enum`, `<T: Trait>` หรือ `service`
- key ที่มาจากข้างนอกใช้ `std.SecureMap` ไม่ใช้ `Map`
- เรียกคำสั่งระบบที่รับ path ถี่ ๆ ใช้ `@ptr path: [u8]` ปิดท้ายด้วย 0 ไม่ใช้ `std.ffi.CStr` ซึ่งเพิ่ม 3 คำสั่งระบบต่อหนึ่ง path
- `Vec.pop` กับ `Vec.insert` เป็นแบบล้มเหลวได้ ต้องมี `try` หรือ `?` · ต่อ Vec ด้วย `append_move(move b)` หรือ `append_copy(b)`
- closure ที่รับมาเป็น parameter ใช้หลัง `scope { }` หรือหลังรายการ `[fork … for …]` ใน scope เดียวกันไม่ได้ (`UseUninit` ตอนเทสต์หรือ build ทั้งที่ `check` ผ่าน) ให้แยก `scope` เป็นฟังก์ชันของตัวเอง
- `??` ใช้กับ `Option` เท่านั้น ผลที่ล้มเหลวได้ใช้ `try { f()? } catch { _ => ค่าแทน }`
- field `priv` ใน `pub struct` ทำให้ package อื่นเขียน `ชื่อ {}` ไม่ได้

## UI
- หน้าจอ = `draw(state, mut v)` วาดอย่างเดียว + `on(mut state, msg, cmds)` แก้ state อย่างเดียว
- `v.paint_text` กับ `v.paint_rect` วาดลง node ล่าสุด จึงต้องเรียกก่อนประกาศลูกตัวแรก ไม่งั้นไปโผล่ในลูกและถูกตัดหาย
- ใช้ key เดิมทุกเฟรม ไม่งั้น focus และ animation หาย · `ui.StyleId` อยู่ได้เฟรมเดียว เก็บ `ui.Style` แทน
- เทสต์หน้าจอไม่ต้องเปิดหน้าต่าง: `ui.Scene.open` + `ui.FakeShell {}` + `ui.OutlineText {}`

บทเรียนจาก repo ข้าง ๆ (รุ่น 0.0.23 ต้องลองซ้ำก่อนเชื่อ): `/Volumes/SSD1TB/program-files/ME/buku/.claude/knowledge/blood/INDEX.md`
- ข้อความบนจอใช้ฟอนต์จาก `Theme` (`label` `heading` `small` `mono` `tag`) เท่านั้น `ui.Font.sized` ตรง ๆ ตัดวรรณยุกต์ที่ซ้อนบนสระ เพราะกล่องข้อความสูงเท่าอักษรฝรั่ง
