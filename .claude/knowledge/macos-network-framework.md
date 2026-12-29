# TLS ของ macOS (Network.framework) จาก Blood

| อาการ | สาเหตุ | วิธีแก้ |
|---|---|---|
| macOS เด้งหน้าต่าง "Proxy Authentication Required" ให้ผู้ใช้ connection ค้างที่ `preparing` | proxy ตอบ 407 ให้ proxy ที่ตั้งผ่าน `nw_proxy_config_create_http_connect` | ทำ CONNECT เองบน socket ของเรา ห้ามรันเทสต์ที่ตอบ 407 ให้ framework |
| request ไป `localhost` หรือ `127.0.0.1` ไม่ผ่าน proxy | framework ข้าม proxy ให้เงียบ ๆ แม้ตั้ง match domain | เหมือนข้อบน |
| ใบรับรองถูกปฏิเสธแล้วไม่มี `failed` | มาเป็น state `waiting` | ถือว่าจบแล้วสั่ง cancel เอง |
| `ready` แล้วแต่ server ปฏิเสธทีหลัง | TLS 1.3 แจ้งเรื่องไม่มี client certificate หลัง handshake ของ client จบ | แปลง error ตอนอ่านครั้งแรกเป็น error ของ TLS |
| เปิด 500 เส้นไป server เดียวใช้ 8–14 วินาที | ทุกเส้นที่เปิดใหม่ไล่อัปเดตเส้นเดิมใน privacy context เดียวกัน | แบ่งเป็นหลาย `nw_privacy_context` (10 ชุดเหลือราว 1 วินาที) |
| CPU ต่อ request สูงและเพิ่ม lane แล้วไม่เร็วขึ้น | งาน 82–83% อยู่ใน queue ของ Apple | ดูผลวัดใน `docs/progress.md` แถว S1 และ S8 |
| stack ล้นเมื่อใช้ callback ของ Blood ดัก `malloc` | callback แตะ thread-local ซึ่งเรียก `malloc` อีกที | นับ malloc ด้วยเครื่องมืออื่น |

Secure Transport บน socket ของเราเองใช้ CPU ราวครึ่งของ `oha` แต่ได้สูงสุด TLS 1.2 และเลิกแนะนำตั้งแต่ macOS 10.15

**วันที่** 2026-12-29 (S1)
