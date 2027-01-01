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
- `priv fn Type.method` เรียกได้เฉพาะในไฟล์เดียวกัน ใช้ข้ามไฟล์ให้เขียนเป็นฟังก์ชัน `priv fn ชื่อ(s: Type)`
- `.X if y is .Some(z)` ใน `match` ไม่ผูกชื่อ `z` → เขียน `if` ก่อน `match`
- เก็บ closure ที่จับตัวแปรไว้ใน `let` ไม่ได้ · closure ที่ยืม style ส่งเป็น argument ไม่ได้ ให้ส่งข้อมูลแทน
- ไม่มี type alias (ใช้ `struct`) · `x??` ซ้อนไม่ได้ · คืนค่าแบบ `mut` ไม่ได้ · `std.mem.replace` แทน `take` เมื่อไม่มี Default
- `assert` ไม่รับข้อความท้าย · ชื่อฟังก์ชันซ้ำใน namespace เดียวกันไม่ได้ รวมไฟล์เทสต์
- เทสต์ใน `pkg/request/send` ที่ `assert` ล้มภายใน `stage { }` จะค้างจนหมดเวลา ให้คืนค่าออกมาก่อนแล้วค่อย `assert`
- เทสต์ความเร็วต้องรันแบบ `--release`
- `check` ผ่านยังไม่แปลว่า `build --release` ผ่าน → build หลังรวมงานใหญ่
- `std.bytes.find_byte(buf, from, to, x)` คืน `to` เมื่อไม่พบ ไม่ใช่ `Option`
- `text[a..b]` เป็น view → `.clone()` ก่อนเก็บ · `.clone()` ของ `view T` ยังเป็น view → `.to_owned()`
- arm แรกของ `match`/`if` ที่ไม่มีชนิดคาดหวังต้องเขียนชื่อ enum เต็ม
- array คงที่ (`[T; N]`) ไม่มี method → `X[0..X.len()]` แล้วใช้ `any`, `find_index` (ไม่มี `contains`)
- `$$` ในสตริงคือ `$` · ไม่มี `Vec.join` (ใช้ `std.text.join`), `rfind_index`, `Range.rev`
- ใน scope เดียวที่มี `fork` หลายตัว เพิ่ม `needs` ให้ตัวหนึ่ง (เจอกับ `request.cookie.Cookies` และ `store.history.History`) อาจทำให้ build release ล้ม (`UseUninit … fork`) ทั้งที่ `check` ผ่าน → แยกงานไปอีกฟังก์ชันที่มี `scope` ของตัวเอง และ build release ทุกครั้งที่แก้ `main.blood`
- closure ที่รับค่าแบบ move ต้องเขียน `{ move x => … }` · `match` แก้ค่าข้างในไม่ได้ ใช้ `std.mem.replace(mut x, .None)` แล้วใส่คืน
- `Vec<u8>` จากข้อความใช้ `std.bytes.of_str(s)` หรือ `v.push_bytes(s)` · ย่อเลขใช้ `.to_u32()` · `region` เป็นคำสงวน
- `x.split("\n").next()` กับค่าชั่วคราวใช้ไม่ได้ → `x[..std.bytes.find(x, 0, x.len(), "\n")]`
- error ต้องเป็น struct หรือ enum (`fails { str }` ไม่ได้) · `const` ที่เป็น `str` ใช้เป็น pattern ไม่ได้ → `x if x == CONST`
- option ของคำสั่งใช้ `@derive(cli.Command)` กับ `cli.parse_versioned<T>(ชื่อ, รุ่น, args)` (ไม่มี `std.` นำหน้า)
- `layer` ที่รับ `Hub` หรือ `Channel` ต้องได้จากพารามิเตอร์ของฟังก์ชัน ตัวแปร local ได้ `layer_captures_borrow` → แยกฟังก์ชัน
- ตัวแปร local ที่ชื่อเดียวกับฟังก์ชันบังฟังก์ชัน · struct ชื่อ `Show` หรือ `Eq` บัง `@derive`
- ฟังก์ชันที่รับ closure แล้วคืน struct ถูกมองว่ายืมจาก closure (`view_escapes`) → ใช้ `service`
- เทสต์ที่แก้ตัวแปรของเครื่องหรือใช้ `FilesControl` ในฟังก์ชันช่วยต้องประกาศ `needs` ของมัน
- struct ที่มี field `priv` สร้างจาก namespace อื่นไม่ได้ · เขียน field `priv` จาก namespace อื่นก็ไม่ได้ (รวมในเทสต์)
- `let .Some(x) = … else { assert false; return }` ในลูปซ้อนอาจได้ `UseUninit` → แยกเป็นฟังก์ชัน
- `str` ใช้ `.clone()` (ไม่มี `.to_owned()` ซึ่งมีเฉพาะ view) · ไม่มี `.as_bytes()` → `std.bytes.of_str(s)` · `text.chars()` ให้เลข แปลงกลับด้วย `std.text.from_scalar(c)`
- รายการของข้อความจาก field ของ struct ที่ยืมมา (`[f.a, f.b]`) ได้ `view_escapes` → ต่อด้วย `"${f.a}\n${f.b}"` หรือ `.clone()` ทีละตัว
- `Vec` ไม่มี `.first()` `.last()` · `Vec.get` กับ `Vec.remove` ล้มเหลวได้ · `Option` ไม่มี `.unwrap()` → `.get()?`
- `catch { std.NotFound {} => .None }` คืน Option ไม่ได้ → `=> return` หรือ `=> continue`
- pattern ซ้อนใน `match move msg` ทำให้ arm อื่นที่ move ค่าข้างในได้ `view_escapes` → ตรวจด้วย `if msg is …` ก่อน `match`
- `std.sync.Mutex.new` ในตัวแปร local เป็น linear ต้องปิดหลัง `scope` ด้วย `std.sync.Mutex.into_inner(move x)`
- อ่าน u64 จาก byte ใช้ `std.bytes.load_u64_le(slice, at)` · เปิดไฟล์พร้อมสิทธิ์ใช้ `std.sys.Fs.open_mode_os(std.path.OsPath.from_str(p), .ReadWriteCreateNew, 0o600)`
- `[T]` และ `[str; N]` ไม่มี `.contains` → `.any({ x => x == y })` · `str` ไม่มี `.any` · ไม่มี `.flatten()` · enum ที่เทียบ `==` ต้อง `@derive(Eq)`
- pattern ใน `is .Some(x)` แก้ค่าข้างในไม่ได้ → `x = x.clone().map { move v => … }` แล้วใส่กลับ
- `try` กับฟังก์ชันที่ล้มได้หลายแบบต้องระบุ `let n: Option<u64> = try f()` · `for (a, b) in move list` ถ้าจะเก็บ `b` ต่อ
- fork หลายตัวใน scope เดียวพร้อม `needs` เยอะทำให้ build release ล้ม (`UseUninit`) แม้ `check` ผ่าน → แยก scope และ build release ทุกครั้งที่แก้ `main.blood`
- `fork` ที่ใช้ service ภายใน operation ของ layer ทำให้ layer ที่อยู่เหนือขึ้นไปทั้งหมดต้อง Shareable: `check` ผ่าน แต่เทสต์กับ release ได้ `worker_violation: the worker reaches a layer whose state "param 0"` → ไม่ fork ให้วนถามพร้อมเวลาจำกัด (`request.send.collect_while`)
- เรียก method ของ `Atomic`/`Mutex` ผ่าน view ซ้อนหลายชั้น (`d.nest.tally.sent.fetch_add`) ได้ `[lower] unsupported ownership` เฉพาะตอน build → ย้ายไปฟังก์ชันเล็กที่รับ struct นั้น
- worker ที่ `fork` อ่าน `std.sys.Env` ไม่ได้ตอน build release (`check` ผ่าน) → อ่านบน main thread แล้วส่งค่าไป
- ค่าแทนใน `if … { x } else { .None }` ไม่มีชนิดคาดหวัง → `let a: Option<view T> = …` · ค่าเริ่มต้นของ field เป็น tuple ไม่ได้ ใช้ `[u64; 2]`
- ต่อเงื่อนไขกับ `if <try …> is .Ok(v) && v.f() is .Some(x)` ไม่ผูก `x` → แยกเป็นสองขั้น
- `"${enum}"` ได้ชื่อเต็มพร้อมชนิด · `std.test.fail_msg(ข้อความ)` แทน `assert` ที่มีข้อความ
- `service` เรียกเมธอดของตัวเองไม่ได้ → แยกงานเป็นฟังก์ชันธรรมดา
- method ของ `priv struct` เรียกแบบ `x.f()` จากไฟล์อื่นใน namespace เดียวกันไม่ได้ (`no method`) → ฟังก์ชันธรรมดา `priv fn f(x: T)`
- `guard` ในแขนของ `match` (`if x is .Some(e)`) ไม่ผูกชื่อ `e` · ค่าใน `Box` ดูด้วย `b.view()` เอาออกด้วย `b.take()`
- ฟังก์ชันที่รับ `mut s: State` ของหน้าต่างห้ามเรียกวนกลับมาถึงตัวเองผ่านตัวอื่น (`on` → `assist_event` → `on`): 0.0.26 จำจุดที่แก้ของกลุ่มที่เรียกวนกันได้แค่ 256 จุด เกินแล้วทุก `mut s` ของตัวแปรท้องถิ่นทั้งแอปได้ `cannot_mutate_immutable_borrow` แม้โค้ดตรงนั้นไม่ผิด → ส่งข้อความด้วย `c.send(...)` หรือคืนค่าให้ `on` เรียก `handle`
- enum ที่มีตัวเองอยู่ข้างในใช้ `Box<T>` · ฟังก์ชันที่รับ `mut s` แล้วเรียกตัวเองกับ state ที่ซ้อนอยู่ข้างใน คอมไพเลอร์ปฏิเสธ → แยกเป็นสองฟังก์ชัน (`on` กับ `act` ใน `request/http/update.blood`)
- `f() catch { _ => … }` และ `f() ?? return x` ไม่ใส่ `try` ข้างหน้า · เทียบผลของ `try` ต้องมีวงเล็บ `(try f()) != .Ok(true)` · หลายคำสั่งใช้ `try { … }`
- `let xs = [a]` ได้ array ขนาดคงที่ → `let xs: Vec<T> = [a]` · tuple เกิน 7 ช่องไม่มี `==`
- แก้ `p.x` ระหว่างวน `p.y` ไม่ได้ → เก็บรายการของ path หรือ id ออกมาก่อน
- `provide { X.Live(s.hub) }` ใน closure ของเทสต์ถูกปฏิเสธ → แยกเป็นฟังก์ชัน

- list comprehension มี `for` ได้ชั้นเดียว สองชั้นเป็น `syntax_error` · `syntax_error` หรือชื่อ field ซ้ำในไฟล์เดียวทำให้ทั้ง namespace ขึ้น `unbound_name` → หา `syntax_error` ก่อน
- `std.path.parent(p)` กับ `file_name(p)` ล้มเหลวได้ ใช้ `?? …` · `Vec.find` คืนค่า ไม่ใช่ view → ฟังก์ชันที่คืน `Option<view T>` ต้องวน `for`
- `std.mem.take` ใช้ได้เฉพาะชนิดที่มี `std.Default` · struct literal ที่มี `..base` ต้องเขียน `..base` ท้ายสุด
- ในข้อความของเทสต์ `$` ต้องเขียน `$$` · ตัวแปรของ `for` เป็นการยืม → `.clone()` ก่อนเก็บ

## UI
- หน้าจอ = `draw(state, mut v)` วาดอย่างเดียว + `on(mut state, msg, cmds)` แก้ state อย่างเดียว
- `v.paint_text` กับ `v.paint_rect` วาดลง node ล่าสุด จึงต้องเรียกก่อนประกาศลูกตัวแรก ไม่งั้นไปโผล่ในลูกและถูกตัดหาย
- `v.paint_text` วาดบน `v.rect` ไม่ได้ ต้องอยู่ใน `v.row` หรือ `v.col`
- `v.scope(...)` ไม่สร้าง node: `widget.form.holds` และ `scene.rect_of` ต้องใช้ id ของ row หรือ col จริง
- ลำดับของปุ่ม: `v.on_key` ของช่องที่ถือโฟกัส → `v.on_input` → ช่องข้อความ → `v.key` ซึ่งไม่ทำงานเมื่อมี dialog บัง · ปุ่มคู่ ⌘ ผ่านแถบเมนูก่อนเสมอ
- เทสต์ที่เรียก `on(...)` ตรง ๆ ต้อง `scene.invalidate()` ก่อนวาดใหม่
- `ui.Window.headless(.Dark)` วัดความกว้างอักษรได้ 0 → เทสต์ที่ต้องวัดใช้ `ui.Window.open(...)`
- Tab ข้ามของที่อยู่นอกกรอบมองเห็น → ฟอร์มยาวใช้ `widget.form.Stop.follow` ข้อความยาวใช้ `widget.form.reader`
- ใช้ key เดิมทุกเฟรม ไม่งั้น focus และ animation หาย · `ui.StyleId` อยู่ได้เฟรมเดียว เก็บ `ui.Style` แทน
- เทสต์หน้าจอไม่ต้องเปิดหน้าต่าง: `ui.Scene.open` + `ui.FakeShell {}` + `ui.OutlineText {}`

บทเรียนจาก repo ข้าง ๆ (รุ่น 0.0.23 ต้องลองซ้ำก่อนเชื่อ): `/Volumes/SSD1TB/program-files/ME/buku/.claude/knowledge/blood/INDEX.md`
- ข้อความบนจอใช้ฟอนต์จาก `Theme` (`label` `heading` `small` `mono` `tag`) เท่านั้น `ui.Font.sized` ตรง ๆ ตัดวรรณยุกต์ที่ซ้อนบนสระ เพราะกล่องข้อความสูงเท่าอักษรฝรั่ง
