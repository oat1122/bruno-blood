# ผลวัด K2 ของ oha และ server ทดสอบ (2026-12-29)

Apple M4 10 core, RAM 16 GB, macOS 27.0, Blood 0.0.26 แบบ release, `oha` 1.17.0 ค่ากลางของ 10 รอบ รอบละ 3 วินาที HTTP/1.1 keep-alive คำตอบ 11 byte นับเฉพาะรอบที่ทุกคำตอบเป็น 200 และครบทุก byte

## HTTP ธรรมดา (`http-full.json`)

| worker | connection | req/s (ช่วง) | CPU µs ต่อ request | RAM MB | p50 ms | p99 ms | core ของ `oha` | core ของ server |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 50 | 247186 (97445–274724) | 4.1 | 225 | 0.2 | 0.57 | 1.01 | 1.1 |
| 1 | 500 | 167906 (60741–248337) | 6 | 152 | 2.65 | 8.68 | 0.98 | 0.88 |
| 2 | 50 | 212012 (136879–250462) | 8.9 | 208 | 0.21 | 0.54 | 1.89 | 2.22 |
| 2 | 500 | 250541 (123468–273114) | 7.9 | 231 | 1.92 | 3.5 | 1.96 | 2.29 |
| 10 | 50 | 210790 (182865–216529) | 21 | 210 | 0.21 | 0.8 | 4.32 | 2.41 |
| 10 | 500 | 213424 (169538–222317) | 19.9 | 234 | 2.04 | 8.29 | 4.32 | 2.71 |

- ใช้ `oha` แบบ 1 worker เป็นคู่เทียบ เพราะมันใช้ CPU เต็ม 1 core ขณะที่ server ใช้ราว 1 จาก 4 worker คอขวดจึงอยู่ที่ `oha`
- `oha` 1 worker สองตัวพร้อมกันได้รวม 257,634 (50 connection) และ 270,512 req/s (500 connection) ดู `http-capacity-pairs.json`
- ค่ากลางระหว่างชุดยังต่างกันเกิน 10% ในบางแถว เพราะเครื่องมีงานอื่น ให้เทียบแบบวัดสลับกันทีละคู่เท่านั้น ห้ามเทียบกับตารางนี้ตรง ๆ
- `http-capacity.json` และ `http-capacity-confirm.json` เป็นสองชุดก่อนหน้า วัดใน sandbox จึงไม่มี CPU และ RAM

## Connection หลุดที่ 500 เส้น

macOS จำกัดคิวรอ `accept` ไว้ที่ `kern.ipc.somaxconn` ซึ่งเครื่องนี้คือ 128 แม้ server จะขอ 1,024 เส้นที่เปิดพร้อมกันเกินนี้จะถูก kernel ตัด listener ภาษาอื่นที่ไม่ `accept` ก็เหลือ 128 เส้นเท่ากัน ทางแก้โดยไม่แตะค่าระบบคือให้ตัวยิงเปิดทีละไม่เกินราว 100 เส้น

## HTTPS

`httpd` ของ macOS ใช้วัดความเร็วไม่ได้: ที่ราว 50,000–60,000 req/s ใช้ CPU 6–8 core ขณะที่ `oha` ใช้ไม่ถึง 1 core และปิดบางเส้นที่ยังใช้อยู่เมื่อเปิด 500 เส้น

## ผลที่ไม่นับ

- `disturbed/http-capacity-repeat*`, `disturbed/http-capacity-pairs*`: เครื่องถูกงานอื่นกวนช่วง 15:32:41–15:35:29
- `disturbed/tls1.2-*`: `httpd` เป็นคอขวด
- `*-rejected.jsonl`: รอบที่มี error แต่ละรอบถูกวัดใหม่ และไฟล์รวมทุกชุดไว้ด้วยกันโดยไม่ได้ระบุว่ามาจากชุดไหน

## วัดซ้ำ

```sh
bench/oha/run.sh http full
```

# ผลวัด Bruno 4.4.0 (K2, 2026-12-29)

เครื่องเดียวกัน แอปอยู่บน SSD ภายนอก หน้าต่าง 1280×768 โปรไฟล์ชั่วคราว ข้อมูลที่สร้างขึ้นเอง และ server บน 127.0.0.1 เท่านั้น แถวดิบอยู่ใน `bruno-*.jsonl` แถวที่มี `excluded` ไม่ถูกนับและบอกเหตุไว้ในแถว

| วัดอะไร | n | ค่ากลาง | ช่วง |
|---|---:|---:|---:|
| V1 เปิดครั้งแรกสุดของเครื่อง | 1 | 4,681 ms | – |
| V1 เปิดเย็น: ไฟล์แอปที่ clone ใหม่ โปรไฟล์ใหม่ | 10 | 4,329 ms | 3,970–5,756 |
| V1 เปิดซ้ำ โปรไฟล์ใหม่ | 10 | 1,540 ms | 1,417–2,647 |
| V1 เปิดซ้ำ โปรไฟล์เดิม | 17 | 1,549 ms | 1,369–3,430 |
| V2 RAM ขณะว่าง รวม 4 process | 5 | 350.8 MB | 344.7–389.7 |
| V2 RAM ขณะว่าง ตัดส่วนที่ใช้ร่วมกัน | 5 | 348.7 MB | 342.5–388.7 |
| V3 CPU ใน 60 วินาทีที่ว่าง | 5 | 180 ms (0.30% ของ 1 core) | 150–380 |
| V4 เปิด 5,000 request ครั้งแรก นับจากคลิก | 15 | 3,577 ms | 3,264–3,762 |
| V4 ครั้งแรก นับจากเปิดแอป | 15 | 4,989 ms | 4,681–5,810 |
| V4 เปิดแอปใหม่ นับจากเปิดแอป | 5 | 4,942 ms | 4,808–5,086 |
| V5 ส่งครั้งแรก | 1 | 81.0 ms | – |
| V5 ส่งครั้งต่อ ๆ ไป | 20 | 41.0 ms | 31.8–62.4 |
| V6 `/big` จาก Send ถึงคำเตือนเรื่องขนาด | 3 | 3.67 s | 3.53–3.98 |
| V6 `/big` จาก View ถึงข้อความแรก | 3 | 15.08 s | 11.32–17.94 |
| V6 `/big` RAM ก่อนส่ง → เมื่อแสดง | 3 | 0.51 → 4.74 GB | 4.53–4.79 เมื่อแสดง |
| V6 `/big` RAM สูงสุดที่อ่านได้ | 3 | 4.75 GB | 4.56–4.80 |
| V6 `/big` เฟรมที่นานสุดตอนเลื่อน | 3 | 327 ms | 299–1,258 |
| V6 `/big-line` | 3 | เกิน 10 GB ถูกหยุดทั้ง 3 รอบ | – |
| V6 `/big-deep` | 3 | เกิน 10 GB ถูกหยุดทั้ง 3 รอบ | – |
| V7 1,000 GET ที่ตอบช้า 20 ms | 5 | 70.98 s | 67.50–72.48 |
| V7 งานจริง: login, CRUD, ตัวแปร | **2** | 121.24 s | 119.99–122.50 |
| V7 1,000 GET ที่ตอบทันที | **2** | 47.74 s | 47.49–47.99 |

ทุกรอบของ V7 ผ่าน 1,000 ไม่ผ่าน 0 ข้าม 0 เป็น 1,000 request ที่ไม่ซ้ำกันและเรียงตาม `seq` ตามสถานะในแอป และ server นับได้ 1,000

## นาฬิกาเริ่มและหยุดเมื่อไร

- **V1** เริ่มเมื่อสั่งเปิด process หยุดเมื่อคลิกปุ่มซ่อนแถบข้างแล้วเฟรมที่เปลี่ยนถูกวาด
- **V2, V3** รอหน้าโหลดเสร็จ แล้วอีก 30 วินาที V2 รวม `phys_footprint` ของทุก process ส่วน V3 เทียบเวลา CPU ก่อนและหลัง 60 วินาที
- **V4** หยุดเมื่อสถานะในแอปมีครบ 5,000 request แถวบนสุดอยู่ในหน้า และผ่านไปอีกสองเฟรม ทั้งครั้งแรกและหลังเปิดใหม่ นับจากหน้าไม่ได้เพราะแถบข้างสร้างเฉพาะแถวที่เห็น หลังเปิดใหม่ Bruno เปิด collection เดิมให้เอง จึงไม่มีคลิกให้เริ่มนับ
- **V5** เริ่มที่คลิก Send หยุดเมื่อเนื้อหาของคำตอบครั้งนั้นถูกวาด ใช้ `POST /counter` ที่ตอบเลขใหม่ทุกครั้ง คำตอบเก่าบนจอจึงหยุดนาฬิกาไม่ได้ **ไม่ได้หักเวลาของ server** เพราะ server ไม่รายงานเวลาของตัวเอง และตอบโดยไม่หน่วง
- **V6** ช่วงแรกเริ่มที่คลิก Send ช่วงสองเริ่มที่คลิก View จากนั้นเลื่อน 5 วินาที RAM สูงสุดอ่านทุกราว 0.5 วินาที จึงอาจพลาดยอดสั้น ๆ รอบที่ถูกหยุดไม่เข้าค่ากลางของช่องใดเลย
- **V7** เริ่มที่คลิก Run หยุดเมื่อปุ่ม Run Again ขึ้น ตรวจทุก 500 ms ค่าจึงเกินจริงได้ไม่เกิน 0.5 วินาที

## การเฝ้าดูทำให้ Bruno ช้าลงไหม

วัด 1,000 GET ที่ตอบช้า 20 ms สลับกัน 3 คู่ ระหว่างเฝ้าทุกการเปลี่ยนของหน้า กับตรวจทุก 500 ms

| คู่ | เฝ้าทุกการเปลี่ยน | ตรวจทุก 500 ms |
|---:|---:|---:|
| 1 | 69.50 s | 72.48 s |
| 2 | 70.78 s | 70.98 s |
| 3 | 68.25 s | 70.49 s |

ไม่พบว่าการเฝ้าทำให้ช้าลง แบบเฝ้าออกมาเร็วกว่าทั้งสามคู่ (0.2–3.0 วินาที) แต่ช่วงของสองแบบซ้อนกันและมีแค่ 3 คู่ จึงถือว่าต่างกันไม่เกินความแกว่งระหว่างรอบ ตารางหลักใช้แบบตรวจทุก 500 ms

## สิ่งที่ยังไม่รู้

- **V7 งานจริงและตอบทันทีมีแค่ 2 รอบ** จอล็อกเมื่อ 18:19:49 จึงตัด 8 รอบหลังจากนั้นออก ต้องวัดเพิ่มอย่างละ 3 รอบตอนจอไม่ล็อก รอบที่ตัดออกได้ 119.99–120.49 s และ 45.48–47.51 s
- V6 มีแค่ 3 รอบต่อแบบ และไม่รู้ RAM สูงสุดจริงกับความลื่นของ `/big-line` และ `/big-deep`
- การเปิดเย็นสองชุดมีค่ากลางต่างกัน 11% (4,069 กับ 4,516 ms) และล้าง dyld shared cache, framework ของระบบ กับ cache ของ GPU ไม่ได้
- V4 ไม่ได้ล้าง file cache ของ collection จึงเป็นค่าของไฟล์ที่ระบบเคยอ่านแล้ว
- เครื่องมีงานอื่นอยู่ตลอด ค่า load 1 นาทีของแต่ละรอบอยู่ในช่อง `load1`

## วัดซ้ำ

สั่งจากรากของ workspace ตอนจอไม่ล็อก ตัววัดไม่เก็บรอบที่จอล็อก V6 ใช้ RAM ถึง 10 GB ให้เช็กหน่วยความจำว่างก่อน

```sh
mkdir -p bench/server/.blood bench/dataset/.blood build/rival build/rival-data
tools/blood.sh build bench.rival.main -o build/rival-bench
tools/blood.sh build bench.server.main --opt 3 -o bench/server/.blood/server
tools/blood.sh build bench.dataset.main --opt 3 -o bench/dataset/.blood/dataset
for kind in nested slow realistic; do bench/dataset/.blood/dataset $kind "$PWD/build/rival-data/$kind"; done

for kind in fresh repeat copy; do tools/queue.sh build/rival-bench start --kind $kind --runs 5 --work "$PWD/build/rival" --out start.jsonl; done
tools/queue.sh build/rival-bench memory --work "$PWD/build/rival" --out memory.jsonl
tools/queue.sh build/rival-bench cpu --work "$PWD/build/rival" --out cpu.jsonl
bench/rival/serve.sh delayed collection --collection "$PWD/build/rival-data/nested" --expect 5000 --runs 2 --out collection.jsonl
bench/rival/serve.sh immediate request --runs 21 --out request.jsonl
bench/rival/serve.sh delayed body --kind big --out body.jsonl
bench/rival/serve.sh delayed batch --collection "$PWD/build/rival-data/slow" --expect 1000 --kind slow --out batch.jsonl
bench/rival/serve.sh delayed batch --collection "$PWD/build/rival-data/realistic" --expect 1000 --kind realistic --out batch.jsonl
bench/rival/serve.sh immediate batch --collection "$PWD/build/rival-data/slow" --expect 1000 --kind instant --out batch.jsonl
build/rival-bench report --out batch.jsonl
```

`--watch` ของ `batch` เปลี่ยนไปเฝ้าทุกการเปลี่ยนของหน้า
