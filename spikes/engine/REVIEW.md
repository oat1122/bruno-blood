# ผลตรวจ S7 (commit 9bd550a): **MUST FIX**

## ข้ออ้างของผู้เขียน
| # | ผล | หลักฐาน |
|---|---|---|
| 1 ความเร็ว V8 | ไม่ได้ตรวจ | ผู้ประสานงานวัดเอง |
| 2 ตรวจและนับครบทุก response | **PARTLY** | ยิง server ทดสอบ 1 รอบ (50 connection, 2 worker): client 712382 = server 712382 แต่ข้อ A ทำให้นับผิดได้ และข้อ B ปฏิเสธคำตอบที่ถูก |
| 3 ไม่จอง heap ต่อ request | **TRUE** | รอบเดียวกัน `allocs=0`, `hot=712281` · ต่อใหม่ทุก request: 60 request จองเท่ากับ 10 แต่ `Report` ไม่ได้วัดกรณีนี้ (`hot=0`) ดังนั้น `allocs=0` ตรงนั้นไม่ใช่หลักฐาน |
| 4 timeout/cancel ไม่ส่งซ้ำ | **TRUE** | server เห็น GET เดียว ทั้งตอน timeout และตอนสายถูกปิด · cancel มีแค่เทสต์เดิมที่ผ่าน |
| 5 เสียบ transport อื่นได้ | **PARTLY** | interface พอ และเทสต์ callback เดิมผ่าน แต่ลองแค่ 1 สาย 1 request ไม่มี short read/write หรือ error จาก callback |

## ต้องแก้
**A. คำตอบเกินถูกนับเป็นคำตอบของ request ถัดไป** · `pool/run.blood:76-90` (buffer 16384 ที่ `:30`)
- Input: GET แรกได้ response ขนาด 16384 byte พอดี สองชุดติดกัน แล้ว server ไม่ตอบ GET ที่สอง
- ผลผิด: `requests=2 success=2 errors=0` · ผลถูก: success ไม่เกิน 1 และทิ้งสายนั้น
- เหตุ: อ่านเต็ม buffer แล้วส่งต่อทันที ไม่เช็กว่ายังมี byte ค้าง ถ้า server ตอบต่อ คำตอบจะเลื่อนไปหนึ่งลำดับ ยอดรวมจึงยังอาจตรงกับ server ได้
- เทสต์: `pool/review_tests.blood:102` (ไม่ผ่านทุกครั้งที่รัน)
- ถ้าชุดที่สองมาคนละ packet ก็เกิดได้เป็นบางครั้ง (เห็นจริง แต่ไม่คงที่ จึงไม่เก็บเป็นเทสต์) ถ้ามาถึงหลังส่ง request ถัดไปแล้ว HTTP/1.1 แยกไม่ออก

**B. 204 และ 1xx ที่มี `Content-Length` ถูกนับเป็น error** · `h1/response.blood:55` และ `:49`
- Input: `HTTP/1.1 204 No Content\r\nContent-Length: 0\r\n\r\n` หรือ `100 Continue` ที่มี `Content-Length: 0` แล้วตามด้วย 200
- ผลผิด: `Invalid` · ผลถูก: จบที่บรรทัดว่างไม่ว่ามี header อะไร (RFC 9112 ข้อ 6.3)
- เทสต์: `h1/review_tests.blood:24`, `:28`, `pool/review_tests.blood:196`

**C. error ครั้งเดียวทำให้สายนั้นหยุดยิงถาวร** · `pool/run.blood:54-58` (`failed` ไม่ใส่ slot กลับ `waiting`)
- Input: server ปิดสาย keep-alive ตอนเรากำลังใช้ซ้ำ หรือตอบ 500 หนึ่งครั้ง · timeout ใช้โค้ดทางเดียวกัน
- ผลผิด: ไม่ต่อใหม่ จำนวนสายลดลงเรื่อย ๆ และจบก่อน `until` ถ้าสายหมด · ผลถูก: นับ 1 error แล้วส่ง request **ใหม่** ต่อ
- เทสต์: `pool/review_tests.blood:145`, `:154`
- `README.md:16` เขียนพฤติกรรมนี้ไว้ จึงเป็นการออกแบบ ไม่ใช่ความพลั้งเผลอ แต่ใช้ยิงโหลดจริงไม่ได้ ถ้ายอมรับสำหรับ spike ข้อ A กับ B ก็ยังต้องแก้

## ลองแล้วผ่าน
- ส่งทีละ byte พร้อม 103, chunk extension, trailer · สอง response ใน packet เดียว (1 error)
- `Connection: close` กลางรอบ (5 request, 2 สาย) · ปิดหลังส่ง body ครึ่งเดียว
- 304 ที่มี `Content-Length` · HEAD · header 20 KB
- `Content-Length` ขัดกัน และ `Content-Length` คู่กับ `Transfer-Encoding`: ปฏิเสธทุกจุดตัด
- คำตอบช้าหลัง timeout ไม่ถูกนับ เพราะปิดสายไปแล้ว
- สายถูกปิดตอนใช้ซ้ำ: ไม่ส่งซ้ำเลย ซึ่งถูกต้องสำหรับ POST

**การจำ response head: ปลอดภัย** เทียบทุก byte ของ head และความยาวรวม ถ้า `Date`, cookie หรือ status เปลี่ยนจะกลับไปใช้ parser ปกติ ลอง 14 แบบจับคู่กันทุกคู่ ผลตรงกับ decoder ใหม่ทุกคู่ แต่ไม่เห็น body ที่เนื้อหาเปลี่ยนแล้วยาวเท่าเดิม ซึ่ง parser ปกติก็ไม่เห็น เพราะเช็กแค่ความยาว

## ของจริงต้องต่างจาก spike
1. ก่อนใช้สายซ้ำ ต้องแน่ใจว่าไม่มี byte ค้าง รวมถึงที่ค้างในชั้น TLS
2. หลัง error ให้ต่อสายใหม่และยิงต่อ พร้อมรายงานจำนวนสายที่ยังทำงาน
3. แยกชนิด error (ต่อไม่ได้, สายหลุด, timeout, status ผิด, response เสีย) ตอนนี้ `Flow.Failed` ไม่บอกเหตุ
4. รับสิ่งที่ spike ปฏิเสธ: `HTTP/1.0`, status line ที่ไม่มีช่องว่างท้าย, header บรรทัดเดียวเกิน 8 KB, `Content-Length` ซ้ำที่ค่าเท่ากัน (อ่านจากโค้ด ไม่ได้ทดสอบ)
5. วัด allocation ตอนต่อสายใหม่ด้วย

## ไม่ได้ตรวจ
ความเร็วเทียบ `oha`, CPU, RAM · TLS จริง · 500 สาย · หยุดภายใน 200 ms เมื่อหลายสาย (เทสต์เดิมใช้สายเดียว) · `check` และ `lint`

## ผลเทสต์
ชุดเดิมของผู้เขียน:
`ok listed=0 picked=15 executed=15 passed=15 failed=0 skipped=0 refused=0`

`tools/blood.sh test spikes/engine/h1/review_tests.blood spikes/engine/pool/review_tests.blood`:
`listed=0 picked=16 executed=13 passed=10 failed=6 skipped=0 refused=0 cached=3`
ที่ไม่ผ่าน 6 ตัวคือเทสต์ของข้อ A (1), B (3), C (2)

เพิ่มแค่สองไฟล์เทสต์นี้ใน `/Volumes/SSD1TB/program-files/ME/_worktrees/bruno-blood/bruno-blood-s7r/` ยังไม่ commit และไม่ได้แก้โค้ดที่ตรวจ
