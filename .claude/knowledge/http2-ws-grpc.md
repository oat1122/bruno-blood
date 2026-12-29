# HTTP/2, WebSocket, gRPC จาก package `http` และ `grpc`

| อาการ | สาเหตุ | วิธีแก้ |
|---|---|---|
| ปิดสายแล้ว server ไม่ได้ไบต์สุดท้าย | `cancel` ของ Network.framework ทิ้งข้อมูลที่ยังส่งไม่หมด | รอให้งานส่งที่ค้างเสร็จก่อนค่อย cancel |
| gRPC ได้ `Internal` แทนสถานะจริง | error แบบ trailers-only มาใน HEADERS เดียวที่มี `end_stream` | ใช้ `parse_trailers_only` และ `apply_end_without_trailers` |
| gRPC รอจนหมดเวลาเมื่อ proxy ตอบ 503 | ไม่ดู `end_stream` ของคำตอบที่ไม่ใช่ gRPC | จบ stream ทันทีแล้วแปลง status เป็น `Unavailable` |
| `EnhanceYourCalm` หลังอัปโหลดใหญ่ | package นับ `WINDOW_UPDATE` กับ `PING` เป็นเฟรมว่าง | เพิ่ม `H2Config.max_idle_frames` |
| 204 ที่มี `content-length: 0` ถูกปฏิเสธใน HTTP/2 | `http/h2/fields.blood:531` เข้มกว่าที่ client ควรเป็น ไม่มีค่าให้ปิด | ต้องแก้สำเนาของ package หรือจดเป็นข้อจำกัด |
| stream ค้างหลัง server ส่ง GOAWAY | package ทิ้ง stream ที่เลขเกิน `last` โดยไม่แจ้ง | จบ stream พวกนั้นเอง |
| WebSocket ข้อความเกิน 4 MB ถูกปฏิเสธ | ค่าเริ่มต้น 1 MiB ต่อเฟรม, 4 MiB ต่อข้อความ | ตั้ง `WsClientConfig` |
| WebSocket เสนอ subprotocol ได้ตัวเดียว | package รับค่าเดียว | แก้สำเนาของ package หรือจดเป็นข้อจำกัด |
| ชื่อ method จาก reflection เรียงไม่ตรงไฟล์ | `canon_method_order` เรียงตามชื่อ | อ้างด้วยชื่อเต็ม ไม่ใช้ลำดับ |

`grpc.Channel` และ `H2Socket.connect` ต่อสายเอง ใช้กับ TLS ของเราไม่ได้ ให้ใช้ `H2Conn`, `WsClient` และ `grpc.CallState` ป้อนไบต์เอง

**วันที่** 2026-12-29 (S5)
