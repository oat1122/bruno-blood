# แผนที่ความรู้

ค้นก่อนลงมือ: `rg -il "<คำจาก error>" .claude/knowledge`

- [เวลาและ RAM ตอน compile](compile-cost.md) — `check` รอบแรกนาน, เลือก `BLOOD_JOBS`, compile พร้อมกันกี่ตัว
- [caps และ grants ของ package หนัก](heavy-package-grants.md) — `authority approval required`, `needs ui.WindowHost (.Ffi)`, `undeclared_dep: sql.Row`
- [Codex ใน sandbox](codex-sandbox.md) — `Operation not permitted` ตอนเปิด socket หรือ `index.lock`
- [วัดความเร็วในเครื่อง](loopback-limits.md) — `connection reset` ที่ 500 เส้น, `accept` ได้ `EINVAL`, `httpd` ตัน
- [TLS ของ macOS](macos-network-framework.md) — หน้าต่างถามรหัส proxy, state `waiting`, เปิดหลายเส้นช้า
- [ไฟล์ PAC](macos-pac.md) — `SOCKS5` หายไป, `CFNetworkAgent` กิน CPU
- [เข้ารหัสและ Keychain](macos-crypto-keychain.md) — `SIGBUS` ตอนเซ็น, `SecItemAdd` ได้ `100001`, `-25244`, ชื่อบัญชีทับกัน, `NSNull UTF8String`
- [package `lua`](lua-package.md) — ลูปไม่หยุดเมื่อยกเลิก, error ไม่บอกบรรทัด, เลขใหญ่เพี้ยน, `SIGSEGV` เมื่อสคริปต์ซ้อนกัน
- [หน้าต่างของ `ui`](ui-window.md) — RAM 80 MB หลังวาด, เปิดครั้งแรกช้า, เมนูไม่ขึ้น, ลากแล้วผิดแถว, `CAP_FILE_DROP`
- [ช่องแก้โค้ด](code-editor.md) — ข้อความหายหลังยกเลิก IME, `view_escapes`, สีผิดเมื่อกระโดดกลางไฟล์
- [HTTP/2, WebSocket, gRPC](http2-ws-grpc.md) — `EnhanceYourCalm`, ไบต์สุดท้ายหาย, gRPC ได้ `Internal` แทนสถานะจริง
- [เครื่องยนต์ส่ง HTTP/1.1](http-engine.md) — ต่อสายใหม่บ่อยผิดปกติ, `kevent64` กิน CPU, นับคำตอบผิดตัว
