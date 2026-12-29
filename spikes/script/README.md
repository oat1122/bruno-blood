# S4: Lua ของ Blood ดีพอและเร็วพอไหม

**สรุป: เร็วพอ และแยกสคริปต์จากกันได้สนิท แต่แพ็กเกจ `lua` ที่เผยแพร่ยังขาด 2 อย่าง คือเลขบรรทัดตอนรัน error และการ cancel ลูปที่ไม่จบ** ผมลองแพตช์บนสำเนาแล้วได้ทั้งสองอย่าง (เพิ่มประมาณ 77 บรรทัด ลบ 11) สคริปต์ 10 บรรทัดใช้ 0.018 ms ต่อครั้ง

ผลชุดสุดท้าย บรรทัดแรกคือแพ็กเกจ `lua` ที่เผยแพร่ บรรทัดที่สองคือตัวที่แพตช์:
```
ok listed=0 picked=11 executed=11 passed=11 failed=0 skipped=0 refused=0
ok listed=0 picked=9 executed=9 passed=9 failed=0 skipped=0 refused=0
ok: check
```
`lint` แสดงคำเตือน 7 จุด ไม่มี error และผมไม่ได้เก็บ exit code ไว้ 5 จุดเป็น catch ที่กลืน failure อีก 1 จุดเป็น clone ในลูปซึ่งตั้งใจ และอีก 1 จุดคือ `reply_json` ใน `host.blood:78` ที่ต้องแก้ถ้าจะนำโค้ดไปใช้จริง

## คำตอบรายข้อ
1. **Host layer: ได้** `setVar/getVar`, `res.json()`, `test` และ `expect` ให้ผลถูก ส่วน `null`, `[]`, `{}` ไป-กลับครบ แต่ Lua ไม่มีค่าสำหรับ `null` กับ `[]` จึงต้องให้ prelude ใส่ค่าแทน (`host_tests.blood`)
2. **`bru.sendRequest` ผ่าน Blood service ไป localhost: ได้** (`server_tests.blood`)
3. **รันซ้อน 2 ชั้น: ได้** ตั้งเพดานไว้ที่ 4 ชั้น (`server_tests.blood`)
4. **Cancel: ได้บางส่วน**
   - host call ที่กำลังรอหยุดใน 50 ms ทั้งสองรุ่น
   - ลูปไม่จบบนแพ็กเกจที่เผยแพร่**ไม่สนใจ cancel** จบได้เพราะ step limit เท่านั้น (10 ล้าน step ใช้ 23-49 ms)
   - รุ่นแพตช์ ช้าสุดจาก 20 ครั้ง: ลูปเปล่า 0.018 ms, host call ที่รอ 0.071 ms, `rep` 1 MB 2.4 ms
   - **ช่องโหว่ที่เหลือ:** string pattern ที่ช้ามากไม่เช็ก cancel จึงค้าง 1.69 วินาทีเมื่อตั้ง limit ไว้ 1 พันล้าน step ถ้าใช้ limit มาตรฐานจะจบเองใน 19 ms ด้วย `pattern too complex`
   - limit ทั้ง 5 แบบที่ทดสอบให้ error ชัดเจน ไม่ crash
5. **เลขบรรทัด: วันนี้มีเฉพาะ compile error**
   - วันนี้: compile error ได้ `[string]:2: expected identifier` ส่วน runtime error (`attempt to index a nil value`) และ error จาก host call (`network is off`) ไม่มีบรรทัด
   - รุ่นแพตช์: ได้ `main.lua:3: ...` ทั้ง runtime, host call และ `expect` โดยชี้บรรทัดของผู้ใช้ ไม่ใช่ของ prelude
   - จุดที่แก้อยู่ใน `types`, `parser`, `stdlib`, `vm` ดูทั้งหมดใน `lua_fork.diff`
6. **Isolation: ได้ ถ้าไม่ใช้ VM ซ้ำ** (`isolation_tests.blood`)
   - ใช้ VM ซ้ำ: รั่วทุกอย่างที่ลอง ทั้ง `string.format`, metatable ของ string, `bru`, `expect`, `pcall`, `math.pi`, global, ตารางใน prelude และผลของ `res.json()`
   - clone จาก VM ต้นแบบ หรือสร้าง VM ใหม่จาก chunk ที่ cache ไว้: ไม่รั่วเลย
7. **ความเร็ว: ผ่าน** ต่ำกว่า 1 ms มาก ดูตารางด้านล่าง
8. **JSON 1 MB: ใช้ได้ ยังไม่ต้องทำ lazy value**
   - `res.json()` ทั้งสคริปต์ใช้ 10.7 ms และหน่วยความจำสูงสุด 25.7 MB (โปรแกรมที่ถือแค่ข้อความใช้ 2.2 MB) ผ่านด้วย limit มาตรฐาน
   - parse แล้วอ่านค่าเดียวฝั่ง host ใช้ 0.42 ms และ 3.5 MB จึงควรมีทางลัดอ่านตาม path สำหรับ response ใหญ่
   - ไฟล์ 100 KB ใช้ 1.03 ms

## ตารางเวลา
Release mode, Apple M4 (4 performance + 6 efficiency cores), วัดใต้ `tools/queue.sh`, median ของ 11 รอบ หน่วย µs ต่อสคริปต์:

| วิธี | median | min-max | allocs | KB ที่จอง |
|---|---|---|---|---|
| **clone VM ต้นแบบ + สคริปต์ (แนะนำ)** | **17.9** | 17.5-21.4 | 559 | 79 |
| (a) VM ใหม่ + prelude chunk + สคริปต์ | 31.8 | 31.2-39.7 | 633 | 105 |
| (b) VM เดิม ไม่ collect | 8.4 | 8.0-9.1 | 119 | 9 |
| (b) VM เดิม + `collect()` | 16.4 | 15.6-17.5 | 188 | 22 |
| (c) compile prelude + สคริปต์ทุกครั้ง | 108.3 | 107.4-113.5 | 1634 | 395 |
| clone + compile เฉพาะสคริปต์ | 23.9 | 23.4-27.4 | 651 | 111 |
| สร้าง VM เปล่า | 6.7 | 6.6-9.6 | 140 | 22 |
| clone อย่างเดียว | 6.7 | 6.5-9.3 | 362 | 50 |
| รุ่นแพตช์: clone + สคริปต์ | 19.0 | 18.2-29.6 | 603 | 94 |

เวลาจริง (wall) เมื่อรัน 1,000 สคริปต์ แพ็กเกจที่เผยแพร่ ยกเว้นคอลัมน์สุดท้าย:

| วิธี | 1 thread | 4 threads | 8 threads | 8 threads (แพตช์) |
|---|---|---|---|---|
| clone | 17.8 ms | 5.2 ms | 3.8 ms | 4.0 ms |
| VM ใหม่ | 31.5 ms | 9.3 ms | 6.9 ms | 7.2 ms |

- **หน่วยความจำ:** ประมาณ 71 KB ต่อ VM หลังรันสคริปต์แล้ว (1,001 VM = 73.2 MB, 2,001 VM = 144.4 MB)
- **ส่วนที่แพง:** compile prelude ประมาณ 76 µs และรัน prelude ประมาณ 14 µs (คิดจากผลต่างในตาราง) วิธี clone ตัดทั้งสองส่วนออก `blood profile` จัดเป็น `ALLOCATOR_BOUND`
- **ช่วง 15:32:41-15:35:29:** ผมลบเวลาของ `reuse` ที่วัดในช่วงนั้นและวัดใหม่ตอน 15:41:32 เวลาทุกตัวในรายงานนี้วัดนอกช่วงนั้น ส่วน `memory` ใช้เฉพาะตัวเลขหน่วยความจำ
- **ข้อจำกัด:** load average ตอนเริ่มวัดคือ 5.5 แม้ถือคิวอยู่

## ข้อเสนอสำหรับ D1
1. เตรียม VM ต้นแบบหนึ่งตัวที่ลง host functions และรัน prelude แล้ว จากนั้น `.clone()` ต่อหนึ่งสคริปต์ **ห้ามใช้ VM ซ้ำข้ามสคริปต์**
2. compile สคริปต์ครั้งเดียว แล้วแชร์ `lua.Chunk` แบบอ่านอย่างเดียวข้าม thread
3. นำ `pkg/lua` มาไว้ใน repo พร้อมแพตช์ แล้วเพิ่มการเช็ก cancel ใน pattern matcher
4. ใช้ limit มาตรฐานต่อไป เพราะเป็นตัวกัน pattern ช้าในตอนนี้
5. เมื่อ fork แล้ว ควรเพิ่ม `Value.Null` และ `Value.Array` แทนวิธีใส่ค่าแทนใน prelude (ยังไม่ได้ลอง)
6. เพิ่มฟังก์ชันอ่าน JSON ตาม path ฝั่ง host ส่วน lazy value รอไว้ก่อน

**ความเสี่ยงของแพตช์:** รันเทสต์เดิมของแพ็กเกจ `lua` กับ fork แล้วได้ `picked=70 executed=68 passed=66 failed=4 skipped=0 refused=0 cached=2`
- 3 ข้อเทียบข้อความ error ตรงตัว จึงไม่ตรงเมื่อมี `name:line:` นำหน้า
- 1 ข้อเรียก `error()` ด้วย string 100 KB 200 ครั้งแล้วชน memory limit เพราะการเติมคำนำหน้าคัดลอก string เป็นผลข้างเคียงจริง แก้ได้โดยไม่เติมเมื่อข้อความยาวมาก

ต้องตัดสินใจเรื่อง 4 ข้อนี้ก่อนนำแพตช์ไปใช้

## บทเรียน Blood (อาการ → สาเหตุ → วิธีแก้)
- `linear_not_consumed` เมื่อมีทางออกหลายทาง → `Mutex` เป็น linear → เขียนฟังก์ชันปิดแล้วใช้ `defer Env.close(move env)`
- `linear_not_consumed` เมื่อมี `?` ระหว่าง `fork` กับ `join` → task อาจไม่ถูก join → ห่อด้วย `try { ... }`, join แล้วค่อย `?`
- `service_wiring` ที่ `SecureMap.new()` → ต้องใช้ `std.sys.Random` → spike ใช้ `Map` แต่ของจริงควรใช้ `SecureMap`
- `if try f() is .Ok(_)` ได้ `type_mismatch` → `try` รับ call หรือ block → `try { ...?; true } catch { _ => false }`
- `get_view(k).map { ... }` ได้ `convention_mismatch` → closure ต้องการ `move` → ใช้ `lookup(key)`
- `let k = 0.0` ได้ `untyped_literal` → ต้องระบุชนิด → `let k: f64 = 0.0`
- `dot_call` จากไฟล์อื่น → `priv fn T.f` ใช้ได้เฉพาะในไฟล์ → ใช้ free `priv fn`
- `compile(src, name: x)` ไม่ได้ → label ตอนเรียกไม่ได้ระบุชื่อพารามิเตอร์ → ส่งตามลำดับ
- `std.test.assert_eq` ไม่พิมพ์ค่า → ใช้ `assert a == b`
- `profile --bin` แสดงฟังก์ชันเป็น `???` → จับคู่ชื่อไม่ได้ → ใช้ `profile spike_script.main --release --sample`

## ไฟล์และสิ่งที่ต้องรู้ก่อน commit
โค้ดทั้งหมดอยู่ใน `/Volumes/SSD1TB/program-files/ME/_worktrees/bruno-blood/bruno-blood-s4/spikes/script/` แพตช์อยู่ที่ `lua_fork/` และ `lua_fork.diff` ในโฟลเดอร์นั้น ยังไม่ได้ commit

- **นอกโฟลเดอร์งาน:** `workspace.blood` เพิ่ม member `spikes/script/*` และมี `package.lock` ใหม่ที่ราก worktree ซึ่ง dependency `lua` ต้องใช้ (สร้างแบบ `--offline` ไม่ได้ดาวน์โหลดอะไร)
- **ห้าม commit:** `tools/blood.sh` กับ `tools/queue.sh` ขึ้นเป็น modified เพราะคุณแทนที่ไว้
- **รันเทสต์ของรุ่นแพตช์ซ้ำ:** สั่ง `spikes/script/make_fork.sh` เพื่อสร้าง `on_fork/` ก่อน แล้วลบทิ้งเมื่อเสร็จ (ตอนนี้ลบแล้ว)
- **วัดซ้ำ:** `tools/queue.sh spikes/script/measure.sh <speed|reuse|threads|spin|cancel|memory|json>` ต้อง build `build/spike_lua` และ `build/spike_fork` ก่อน ผลดิบอยู่ใน `build/m_*.txt` ซึ่ง git ไม่เก็บ
- `main.blood` ยาว 236 บรรทัด เกินเกณฑ์ประมาณ 200 ผมไม่ได้แยกเพราะเป็นโค้ดทิ้ง
