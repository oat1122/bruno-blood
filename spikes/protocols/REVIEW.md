# ผลตรวจ S5 (ผู้ตรวจ Claude)

**ผลรีวิว S5 (`aec1a75`): MUST FIX เฉพาะโค้ดของ spike (6 จุด) ส่วนแพ็กเกจ `http`/`grpc` ของ Blood ดีพอให้สร้างต่อ** โดยต้องตั้งค่าเองและอ้อมข้อจำกัดตามรายการด้านล่าง

**ลองอะไรบ้าง** (peer ที่ไม่ใช้โค้ด Blood)
- **HTTP/2 ผ่าน:**
  - Apache `mod_http2` ทั้ง h2c และ Network.framework TLS+ALPN: 3 รอบ รอบละ 4 request บน connection เดียว, ดาวน์โหลด 1 MB ผ่าน window 20,000, อัปโหลด 1 MB, header ใหญ่ (ส่ง 20 kB รับ 28 kB), `set-cookie` ซ้ำ
  - `curl --http2-prior-knowledge` ยิงเข้า `H2Conn` ฝั่ง server และ `openssl s_server` ส่งเฟรมทำมือ
  - เฟรมทำมือ: preface, SETTINGS+ACK, HPACK RFC 7541 C.6, CONTINUATION, window 10 ไบต์, รับเกิน window, RST_STREAM, GOAWAY
- **WebSocket ผ่าน:** key และเฟรมตัวอย่าง RFC 6455, masked server frame, RSV, UTF-8 เสีย, code 1005/1006/1015, fragment แทรก ping ทีละไบต์, echo 10 MB กับ server Python (ws ธรรมดา)
- **gRPC ผ่านในแพ็กเกจ:** gzip flag, trailers-only, `grpc-message` ภาษาไทย, 2 ข้อความใน DATA เดียว, 1 ข้อความส่งทีละไบต์

**บั๊กในโค้ด spike** (ใต้ `spikes/protocols/` มีเทสต์ที่ล้มทุกข้อ)
1. `mac/sender.blood:76` `Link.close` สั่ง cancel โดยไม่รอ `pending`: เขียน 64 ไบต์แล้วปิด 5 ครั้ง server ได้ 0 ไบต์ทั้ง 5 ครั้ง ควรได้ 64 (client Python แบบเดียวกันส่งถึง `s_server` ครบ 320) กระทบ Close frame และ RST ท้ายสาย → `spike tls: 64 bytes…`
2. `rpc.blood:41` (โค้ดแบบเดียวกันที่ `loop.blood:48` อ่านเจอ ไม่ได้ทดสอบ) ไม่ดู `end_stream`: error แบบ trailers-only `grpc-status: 12` กลายเป็น `Internal` ควรเป็น `Unimplemented` พร้อมข้อความ → `spike grpc: trailers-only…`
3. `rpc.blood:43` ไม่ดู `end_stream`: หน้า 503 จาก proxy ทำให้รอจนหมดเวลาแล้วได้ `Fault` ควรได้ `Unavailable` ทันที → `spike grpc: a 503…`
4. `wire.blood:48` ไม่ใช้ `timeout` (ใช้ 8 วินาทีคงที่): deadline 100 ms บน TCP ธรรมดาได้ `Fault "socket read"` ควรได้ `DeadlineExceeded` → `spike grpc: a 100 ms…`
5. `session.blood:31` header ผิดใน stream เดียวทำให้ loop ทั้ง connection จบ ควรจบเฉพาะ stream นั้น → `spike h2: one malformed…`
6. `ws_client.blood:80` เจอเฟรมผิดแล้วออกทันที server ได้แค่ EOF ควรได้ Close 1002 → `spike ws: a protocol error…`

**จุดที่แพ็กเกจเข้มเกินสำหรับ API client** (curl รับ input ของข้อ 1-2 ได้)
1. `http/h2/fields.blood:531` 204 ที่มี `content-length: 0` ถูกปฏิเสธ (ผิด RFC 9110 จริง แต่ผู้ใช้จะไม่เห็น response) ไม่พบค่าตั้งให้ปิด
2. `http/h2/recv.blood:175,240` PING 600 ครั้ง หรือ WINDOW_UPDATE 640 ครั้งหลังอัปโหลด 10 MiB ทำให้ connection ตายด้วย `EnhanceYourCalm` แก้ได้ด้วย `H2Config.max_idle_frames` (ทดสอบกรณี PING แล้ว)
3. `grpc/status.blood:87` code ใน `grpc-status-details-bin` ไม่ตรงกับ `grpc-status` แล้วสถานะจริงหาย

**ข้อจำกัด**
- **เราแก้ได้:** เฟรม 1 MiB และข้อความ 4 MiB ของ WS (`WsClientConfig`), ข้อความ gRPC 4 MiB (`EnvelopeLimits`), คิวส่ง h2 (`max_send_body`), path มี prefix (เปลี่ยน `:path` หลัง `grpc.request_headers`)
- **แก้ไม่ได้:** WS เสนอได้ subprotocol เดียว, ตั้ง `Sec-WebSocket-Version` เองไม่ได้, upgrade ที่ถูกปฏิเสธเหลือแค่ status กับเหตุผล (header/body หาย ข้อนี้มาจากการอ่านโค้ด)

**คำถาม S5**
- (1) h2 TLS และ (2) prior knowledge: ใช้ได้กับ peer ภายนอก ส่วน 100 request พร้อมกันอิงผล `lab.sh` เดิม
- (3) WS: ws ใช้ได้กับ peer ภายนอก ส่วน wss และกรณี server หายอิงผลเดิม
- (4) gRPC: ยังไม่ครบเพราะบั๊ก 2-4 ส่วน 4 รูปแบบ, reflection, runtime `.proto` อิงผลเดิม
- (5) event loop เดียว: อ่าน `loop.blood` แล้ว ไม่ได้รันเอง

**โมดูลจริงต้องต่างจาก spike:** รอส่งหมดก่อน cancel · แยก error ระดับ stream กับ connection และ flush `tx` ก่อนออก · ใช้ `parse_trailers_only`/`apply_end_without_trailers` · ใช้ deadline จริงทุก transport · จบ stream ที่เกิน `last` ของ GOAWAY เอง (แพ็กเกจทิ้งเงียบ) · รองรับ Reset/GoAway/Informational · เพิ่ม `max_idle_frames`

**ไม่ได้ตรวจ:** gRPC กับ server จริงที่ไม่ใช่ Blood (เครื่องนี้ไม่มี), wss กับ peer ภายนอก, proxy, ความเร็ว/หน่วยความจำ และไม่ได้รัน scenario ของ `lab.sh` ซ้ำ

**ผลสุดท้าย** `tools/queue.sh compile sh spikes/protocols/lab.sh test` (เทสต์เดิม 5 ข้อผ่าน ที่ล้มคือบั๊ก 6 + แพ็กเกจ 4):
```
listed=0 picked=40 executed=40 passed=30 failed=10 skipped=0 refused=0
exit 1
```
เพิ่ม `h2_golden_tests.blood`, `ws_golden_tests.blood`, `grpc_golden_tests.blood`, `foreign_peer_tests.blood` ยังไม่ commit ไฟล์ `foreign_peer_tests.blood` ผูกกับ `/private/tmp/claude-501/s/018080665777/scratchpad/s5r` และต้องเปิด Apache ก่อน (`/usr/sbin/httpd -f /private/tmp/claude-501/s/018080665777/scratchpad/s5r/httpd.conf -k start`) จึงไม่ควร commit ทั้งอย่างนี้ Apache ที่เปิดไว้ปิดแล้ว
