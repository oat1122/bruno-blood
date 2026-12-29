**คำตัดสิน S3: MUST FIX** ถ้าจะใช้โค้ดนี้เป็นแบบของแอปจริง โครงแบ่งโมดูล dialog ซ้อน และรายการ 100,000 แถวใช้ได้ ที่พังคือการลาก การปรับขนาดหน้าต่าง และการยกเลิกงาน

## RAM (ข้อ 5)

**87 MB คือช่วงประมาณ 1.2 วินาทีหลังวาดเฟรมล่าสุด ไม่ใช่ค่าตอนว่าง** `main.blood:26-34` สั่ง `.Show(.Tree)` แล้ววัดทันที จึงได้ค่าสูงสุดเสมอ พอหยุดวาดก็ลงเอง ไม่ต้องรอ 60 วินาที

ส่วนประกอบของ spike ที่ 1280x800 จอ 1x (`footprint` หน่วย MiB):

| ส่วน | หลังวาด | นิ่งแล้ว |
|---|---|---|
| ก้อน GPU ที่ kernel ถือ 24 ก้อน ก้อนละ 2 | 48 | ประมาณ 0.6 |
| ภาพหน้าจอ (`CAMetalLayer Display Drawable`) 2 ใบ | 8 | 8 |
| malloc | 17 | 17 |
| `IOAccelerator` | 4.4 | 1.4 |
| อื่น ๆ (framework, stack, page table) | ~9 | ~7 |
| **รวม** | **86** | **34** |

- malloc นับจาก stack ได้ 21.7 MB: โค้ด Blood 5.2, ตาราง glyph ของ `ui` 1.8, ที่เหลือเป็น driver, AppKit, QuartzCore และ ColorSync · `vmmap` บอก fragmentation 0% ดังนั้น malloc pressure relief ไม่น่าช่วย (ไม่ได้ลอง)
- glyph atlas ไม่ใช่ตัวการ เริ่มแค่ 512x512 (`metal_mac.m:55`)

วัดซ้ำด้วย `memory_tests.blood` (หน่วย MB แบบเดียวกับผู้เขียน):

| หน้าต่าง | เฟรมแรก | นิ่ง | เลื่อนต่อเนื่อง | นิ่งหลังเลื่อน |
|---|---|---|---|---|
| ว่างเปล่า 1280x800 | 77 | 29 | – | – |
| spike 1280x800 | 80 | 25 | **93** | 39 |
| spike 2560x1600 (จำนวน pixel เท่า 1280x800 บนจอ 2x) | 95 | 38 | **137** | **73** |

- **หน้าต่างว่างที่เพิ่งวาดก็ 77–82 MB แล้ว** ถ้า 88 MB หมายถึงค่าสูงสุด จะผ่านยากมากบนจอ 1x และไม่ผ่านบน 2x · ถ้าหมายถึงตอนว่าง เหลือให้แอปราว 49 MB (1x) หรือ 15 MB (2x) · `docs/plan.md` V2 เขียนว่า "ตอนเปิดทิ้งไว้" **ต้องให้ user ยืนยันว่า 88 MB วัดตอนไหนและจอแบบไหน**
- วาดทุก 530 ms: ค้างที่ 82 MB ตลอด · วาดทุก 2 วินาที: ลงถึง 29 MB ระหว่างเฟรม

สิ่งที่ทำได้จาก Blood:
1. ไม่พบ API ใน `ui` ที่คืนก้อน 48 MB ก่อนเวลา และซ่อนหน้าต่างที่นิ่งแล้วไม่ลด RAM
2. ห้ามมีอะไรวาดซ้ำถี่กว่าประมาณ 1.2 วินาทีตอนว่าง เช่น caret กะพริบหรือ spinner
3. ลด `maximumDrawableCount` จาก 3 เป็น 2 (`metal_mac.m:6091`) ผ่าน `pkg/mac` น่าจะลดได้ราว 4 MB (1x) หรือ 16 MB (2x) เป็นการคาดจากซอร์ส **ยังไม่ได้ลอง**

## ผลตรวจทีละข้อ

1. **TRUE** message ที่มาช้าถึงโมดูลที่ถูกหลังสลับแท็บ · spike ไม่มีการปิดแท็บหรือลูกชนิดเดียวกันสองตัว ผมทดสอบแยก: ผ่านเมื่อ wrapper จับ `id` ไว้ ส่วน `draft_msg` ใน README แยกลูกสองตัวไม่ได้
2. **PARTLY** dialog ซ้อน 3 ชั้นที่ชั้นบนไม่มีอะไรให้ focus กัน Tab, Enter และคลิกได้ ปล่อยนอกหน้าต่างไม่เปลี่ยนอะไร ที่ผิดอยู่ในตาราง
3. **PARTLY** 100,000 แถวสร้างไม่เกิน 26 แถว · วัดซ้ำได้ median 12.4 µs · ตัวเลขนี้ไม่รวมการจัดตัวอักษรด้วย CoreText, การเข้ารหัสและส่งงาน Metal, GPU และการขึ้นจอ
4. **PARTLY** 100 MB ผ่าน (ช่วงห่างสูงสุด 24 ms) · ยกเลิกได้เพราะ server ทดสอบอ่านตัวแปร `stop` ตัวเดียวกัน ฝั่งรับยกเลิกเองไม่ได้
5. **PARTLY**
   - เวลาเปิดทำซ้ำได้ แต่เปิดครั้งแรกหลัง build คลิกตอบที่ 497 ms และมี 1 ใน 36 ครั้งที่ 662 ms ช้ากว่าเฟรม 495 ms ใกล้กับ `set_idle_wait_ms(500)` ยังไม่พิสูจน์สาเหตุ
   - **CPU ไม่นิ่ง**: 5 รอบได้ 0.07, 0.18, 0.27, 0.99 และ 1.12% (เป้า 0.5%) · รอบ 0.99% ตื่น 4,405 ครั้งแต่วาดแค่ 3 เฟรม · ในรอบที่จับเวลา CPU ขึ้นพร้อมกับ user เริ่มใช้เครื่อง และ `sample` เห็น mouse event กับ accessibility · สองรอบที่เกินเป้าไม่ได้บันทึกการใช้เครื่องไว้

## ข้อผิด (ทุกข้อมีเทสต์ที่ไม่ผ่าน)

ใน `update_tests.blood`:

| ที่ | สิ่งที่ทำ | ได้ → ควรได้ | เทสต์ |
|---|---|---|---|
| `tree/update.blood:15` | ลากแถว 5 แล้วเลื่อน 90 pt ปล่อยบนแถว 14 | ลงแถว 11 → 14 | `a drop lands on the row under the pointer after the list scrolled…` |
| จุดเดียวกัน | แถวบนถูกลบระหว่างลาก * | 12 → 13 | `a drop lands under the pointer after a row above was deleted…` |
| `tree/view.blood:8,15` | เลื่อนจนแถวที่ลากพ้นจอแล้วปล่อย | การลากหาย → ลงแถว 37 | `a drop survives scrolling…` |
| `tree/view.blood:14-16` | Escape ระหว่างลาก | ยังย้ายแถว → ยกเลิก | `Escape during a drag…` |
| `tree/state.blood:19`, `tree/view.blood:7` | หน้าต่างสูง 500 เลื่อนสุด | แถวท้ายอยู่ที่ y=785 → ต้องเห็น | `the last row can be reached…` |
| จุดเดียวกัน | หน้าต่างสูง 1100 | รายการหยุดที่ 800 → เต็มจอ | `the list fills the window…` |
| `tree/state.blood:7`, `view.blood:17` | แถวบนถูกลบขณะเมนูเปิด * | เลือกผิดรายการ → รายการเดิม | `the context menu keeps its item…` |
| `tree/view.blood:28-34` | คลิกนอกเมนู | เมนูค้าง → ปิด | `a click outside the context menu…` |
| `update.blood:6` | ปิด dialog ที่เปิดขณะ focus ปุ่ม Edit | focus ไม่กลับไปที่ Edit → กลับ | `Back returns focus…` |

\* spike ไม่มีปุ่มลบแถว เทสต์แก้ state เอง

ใน `attack_transfer_tests.blood`:

| ที่ | สิ่งที่ทำ | ได้ → ควรได้ | เทสต์ |
|---|---|---|---|
| `transfer.blood:27` | server ปิดก่อนครบ | โปรแกรมดับ → คืน error | `a server that closes early…` |
| `transfer.blood:25` | server ไม่ตอบ แล้วยกเลิก | 1 วินาทีแล้วยังค้าง → หลุด | `cancel releases a receiver…` |
| `transfer.blood:78` | โอนครั้งที่สองหลังยกเลิก | โปรแกรมดับ เพราะ `cancelled` ไม่ถูกล้าง → โอนได้ | `a second transfer runs…` |

ผลสุดท้ายของ `offline.sh test app/update_tests.blood --release`:
```
listed=0 picked=22 executed=22 passed=13 failed=9 skipped=0 refused=0
```
ผลสุดท้ายของ `offline.sh test app --release --skip-tag window`:
```
listed=0 picked=31 executed=31 passed=19 failed=12 skipped=0 refused=0
```
ผลสุดท้ายของ `memory_tests.blood` (เปิดหน้าต่างจริง ติด tag `window`):
```
ok listed=0 picked=2 executed=2 passed=2 failed=0 skipped=0 refused=0
ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0
```

## แอปจริงต้องทำต่างจาก spike

- ใช้ `id` ของแท็บและแถวใน message, เมนู และการลาก ไม่ใช้ index · คำนวณแถวปลายทางจากตำแหน่งเลื่อนตอนปล่อย และเก็บสถานะลากไว้นอกแถว
- ให้ความสูงรายการตามหน้าต่าง · จำ focus เดิมก่อนเปิด dialog
- งานเบื้องหลังมี `id` และ state ของตัวเอง ยกเลิกโดยปิด socket หรือใช้ timeout ฝั่ง client และคืน error แทน `assert`
- วัด RAM แยกสามค่า: หลังวาด, นิ่งเกิน 2 วินาที, หลังเลื่อน และวัดบนจอ 2x

**ไม่ได้ตรวจ:** จอ 2x จริง (เครื่องนี้ 1x), ล้าง cache ก่อนเปิด, หน้าต่างแบบ `.Standard`, สลับธีมระหว่างใช้งาน, ยกเลิกสองครั้ง, โอนครั้งที่สองขณะครั้งแรกกำลังหยุด (ทดสอบเฉพาะหลังหยุดแล้ว), เทียบกับ Bruno

ไฟล์เทสต์อยู่ใน worktree ยังไม่ commit: `/Volumes/SSD1TB/program-files/ME/_worktrees/bruno-blood/bruno-blood-s3r/spikes/shell/` (`update_tests.blood`, `attack_transfer_tests.blood`, `memory_tests.blood`) · lint เตือนเรื่อง sleep ใน `attack_transfer_tests.blood` ผมดูเฉพาะท้ายผล lint
