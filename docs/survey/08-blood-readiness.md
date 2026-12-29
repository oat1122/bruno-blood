# 08 — Blood 0.0.26 ทำแอปนี้ได้แค่ไหน

วิธีตรวจ: อ่านซอร์ส header และเอกสารเท่านั้น **ยังไม่ได้ compile หรือรันอะไรเลย** ทุกข้อที่ว่า "ทำได้" แปลว่า "ซอร์สมี API ให้"

**ที่มาของ path**
- `pkg/…` `std/…` `compiler/…` `apps/…` `docs/…` = repo `anomalyco/blood` tag `v0.0.26` (commit `5e39bf1d`) สำเนาชั่วคราวอยู่ที่
  `/Volumes/SSD1TB/caches/blood-src/v0.0.26/` ถ้าหายให้ดึงใหม่ด้วย `gh api repos/anomalyco/blood/tarball/v0.0.26`
- `std.sig` `pkg.sig` = `~/.blood/toolchains/v0.0.26/share/skill/` · คู่มือ = `~/.blood/toolchains/v0.0.26/share/guide/`
- `SDK:` = `/Library/Developer/CommandLineTools/SDKs/MacOSX27.0.sdk/System/Library/Frameworks/` (เครื่องนี้ macOS 27.0)

## 1. สรุป

1. ทำได้ แต่มี 3 เรื่องที่ต้องลองก่อนลงแรงใหญ่: TLS ของ macOS, ช่องแก้โค้ดมีสี, และเวลา/RAM ตอน compile
2. **TLS ของ macOS: จากซอร์ส ทำได้โดยไม่ต้องเพิ่มไฟล์ C** ใช้ Network.framework ผ่าน `extern service` + `@objc_block` ได้ TLS 1.2 และ 1.3, client cert, ปิดตรวจ cert, CA เพิ่ม, proxy แต่ไม่มีตัวอย่างจริงใน repo ของ Blood ที่ส่ง block ให้ฟังก์ชัน C จึงต้องลองก่อน (T1)
3. ช่องเสียบมีแล้วคือ service `http.Tls` แต่ `ClientFetch`, `H2Socket`, `grpc.Channel`, `wss://` **ไม่ใช้ช่องนี้** เรียก TLS ของ Blood ตรง ห้ามใช้ตัวเหล่านี้กับ HTTPS
4. ต้องเขียนตัวส่ง HTTP/1.1 เอง เพราะ client สำเร็จรูปห้ามตั้ง `Host`, จำกัด method และไม่มี proxy
5. `v.editor` ใส่สีเป็นช่วงไม่ได้ ต้องวาด code editor เองจาก `v.on_input` + `v.paint_text`
6. Lua ใช้ได้ แต่ส่ง function ข้ามไปฝั่ง Blood ไม่ได้ และ error ตอนรันไม่บอกเลขบรรทัด
7. `.app`, icon, `bruno://` ไม่มีคำสั่งสำเร็จรูป ต้องใช้สคริปต์แบบ `bterm` และเขียนตัวรับ URL เอง
8. `docs/goals.md` และ `CLAUDE.md` ยังเขียนว่า TLS ของ Blood ล้วน ต้องแก้ให้ตรงกับการตัดสินใจใหม่ก่อนแจกงาน

## 2. ตารางความสามารถ

สถานะ: **ได้** = มี API · **เขียนเพิ่ม** · **ไม่ได้** · **ต้องลอง** — เครื่องหมาย ◆ = `docs/goals.md` ยังไม่ได้พูดถึง

### 2.1 หน้าจอ (`ui`)

| ความสามารถ | สถานะ | หลักฐาน | ขนาด | หมายเหตุ |
|---|---|---|---|---|
| แก้ข้อความหลายบรรทัด ใส่สีเป็นช่วง | ไม่ได้ด้วย `v.editor` | `pkg/ui/editor.blood:91` รับ font/style ตัวเดียวทั้งช่อง · `pkg/ui/gpu/abi.blood:228` หนึ่ง run มีสีเดียว | — | ใช้แถวถัดไป |
| code editor ที่วาดเอง | เขียนเพิ่ม + ต้องลอง | `v.on_input` `pkg/ui/view.blood:1960` · ชนิด input (มี `Text`, `Composing`) `:1735` · `v.paint_text` `pkg/ui/paint_text.blood:51` · undo/redo ใช้ `ui.doc` (`pkg/ui/doc/`) · แม่แบบ `pkg/ui/terminal/render.blood`, `session.blood` | XL | ใช้ในช่อง body, script, response, GraphQL, docs |
| พิมพ์ใน `v.editor` บน desktop ◆ | ต้องลอง | `pkg/ui/README.md:259-262` บอกว่าตัวจัดการคีย์สำเร็จรูปเป็นของช่อง **single-line** · แก้เอกสารผ่าน `Scene.edit_document` `editor.blood:175` | — | ไม่พบแอปใน repo ที่ใช้ `v.editor` จริง |
| ช่องบรรทัดเดียวที่ `{{var}}` มีสี ◆ | เขียนเพิ่ม | เหตุผลเดียวกับ editor | M | ช่อง URL, header, params ใช้ทุกจุด ให้ใช้แกนเดียวกับ code editor |
| รายการยาว วาดเฉพาะที่เห็น | ได้ | `v.list` `view.blood:875`, `:742`, `ui.VList` | S | ใช้แล้ว rebuild ทั้งเฟรมทุกครั้งที่ย่อขยายหน้าต่าง (README `:254`) |
| ลากวางในหน้าต่าง | เขียนเพิ่ม | `v.on_drag` `view.blood:1704`, `DragEvent` `:1658` | M | ต้องหาจุดวางเอง |
| ลากไฟล์จาก Finder เข้าแอป ◆ | ไม่ได้ (ในตัว) | ค้น `registerForDraggedTypes`, `draggingEntered`, `performDragOperation` ใน `pkg/ui` ไม่พบ | — | ใช้ dialog เลือกไฟล์แทน |
| เมนูคลิกขวา | ได้ | `v.on_right_click` `view.blood:1620` + `ui.kit` menu/popover | S | เป็นเมนูวาดเอง ไม่ใช่เมนูของ macOS |
| หลายหน้าต่าง | ได้ | `ui.app.Runner` `pkg/ui/app/runner.blood`, `spec.blood:78` | S | |
| เมนูบนแถบ macOS ของเราเอง ◆ | เขียนเพิ่ม + ต้องลอง | `pkg/ui/mac/shell_mac.m:2423-2470` สร้าง App/Edit/View/Window ตายตัว · `pkg/ui/menu.blood` ไม่มี host ไหนรับ | M | ทางออก: `pkg/objc` หรือปุ่มลัด `v.key` + เมนูในหน้าต่าง |
| ตัวอักษรไทย: วาด, แบ่งตัวอักษร, ตำแหน่ง cursor | ได้ในซอร์ส + ต้องลอง | CoreText `pkg/ui/mac/metal_mac.m:1571`, `:1660`, `:1734` · เทสต์ `กำ` และ `กั้` `pkg/ui/text/grapheme_cluster_tests.blood:96` | — | ไม่มีเทสต์ภาพที่ตรวจวรรณยุกต์ซ้อน |
| IME | ได้สำหรับช่องสำเร็จรูป | `shell_mac.m:1724`, `:1824`, `:1998` | — | editor ที่วาดเองต้องรับ `Composing` และเรียก `set_ime_cursor` เอง |
| font monospace | ได้ | `FACE_MONO` `pkg/ui/abi.blood:267` → SF Mono `metal_mac.m:1033` | S | ไทยน่าจะใช้ font สำรองที่กว้างไม่เท่ากัน จึงห้ามคิดตำแหน่งด้วย คอลัมน์ × ความกว้าง ให้ใช้ `field_offsets` `pkg/ui/host/abi.blood:471` |
| ไฟล์ใหญ่ | ต้องลอง | การวัดข้อความ cache เฉพาะ ≤ 4,096 ไบต์ `view.blood:350` · ตำแหน่ง cursor จำกัด 1 MiB ต่อข้อความ `pkg/ui/field/offsets.blood:25` | — | แบ่งเป็นบรรทัด วาดเฉพาะที่เห็น บรรทัดยาวมาก (JSON minify) ต้องตัดช่วงเอง |
| ตาราง, tree, split pane | เขียนเพิ่ม | ไม่มีใน `pkg/ui/kit` | L | |
| ทดสอบหน้าจอโดยไม่เปิดหน้าต่าง | ได้ | `ui.Scene.open` + `ui.FakeShell`, screenshot แบบใน `apps/bterm` | S | |

### 2.2 `http` ฝั่ง client

| ความสามารถ | สถานะ | หลักฐาน | หมายเหตุ |
|---|---|---|---|
| header ซ้ำ, ลำดับ, ตัวพิมพ์ | ได้ | `request_wire_head` `pkg/http/client/client.blood` ~325-395 | เขียน Host, UA, Accept, Connection ก่อน header ของผู้ใช้เสมอ |
| ผู้ใช้ตั้ง `Host`, `Content-Length`, `Transfer-Encoding` ◆ | ไม่ได้ | `pkg/http/client/headers.blood` ~97-110 | ต้องเขียนตัวส่งเอง |
| method ที่พิมพ์เอง ◆ | ไม่ได้ | enum ปิด 10 ค่า `pkg/http/http.blood:30-53` | เขียนตัวส่งเอง |
| redirect | ได้ | `HttpStream` ส่งทีละ hop คืน 3xx ให้เรา | นโยบายเขียนเองตาม Bruno |
| timeout, ยกเลิก | ได้ | `HttpStream.open_with_cancel` `pkg/http/h1/stream_client.blood:1350` | DNS และ TCP connect ตัดกลางคันไม่ได้ (`:1343-1349`) ถ้า dial เองใช้ `Net.connect_start/connect_finish` (`std.sig:5722`) ได้ |
| stream, SSE | ได้ | `next_chunk` `:1661`, `next_sse` `:1685` | |
| คลายบีบอัด | ได้ | `http.decode_content` `client/decompress.blood:607` | br เป็น package แยก |
| multipart | เขียนเพิ่ม (S) | ค้นใน `pkg/http` ไม่พบ | body เป็น buffer ทั้งก้อน · upload แบบ stream ยังไม่ได้ตรวจ |
| proxy CONNECT, SOCKS | เขียนเพิ่ม (M) | HTTP ธรรมดา: `HttpStream.open_fd` `:1388` · HTTPS: ดูหัวข้อ 3 | |
| เวลาแต่ละช่วงของ timeline | เขียนเพิ่ม (S) | ไม่มี hook แต่วัดเองได้เมื่อแยกขั้น · ฝั่ง macOS มี `nw_connection_access_establishment_report` `SDK:Network…/connection_report.h:64` | |
| cookie jar | ได้ | `client/cookie_jar.blood:417`, `:675` | อยู่ในหน่วยความจำ บันทึกลงไฟล์เอง · 50/domain, รวม 3,000 · public suffix list ยังไม่ได้ตรวจ |
| HTTP/2 | ได้ผ่านแกนที่ไม่ผูก socket | `H2Conn.open` `pkg/http/h2/h2.blood:564`, `request` `send.blood:311`, `receive` `recv.blood:11` | `H2Socket` ผูกกับ TLS ของ Blood |
| WebSocket | ได้ | แกน `WsClient` `client/ws_client.blood:688` · `WsConn.from_socket` `:1523` | ไม่รับ extension ใด ๆ รวม permessage-deflate (`:380`) |

ตัวอ่าน response ที่ใช้ซ้ำได้: `http.scan_head` `pkg/http/http.blood:595`, `parse_reply_head` `client/client.blood:750`, `ChunkedDecoder` `h1/chunked.blood:27`

### 2.3 Lua

| ความสามารถ | สถานะ | หลักฐาน |
|---|---|---|
| ส่ง table ไป-กลับ | ได้ | `lua.Value.Table(Vec<Entry>)` `pkg/lua/types.blood:72` · table วนหาตัวเองทำให้ error `vm.blood` ~1700 |
| ส่ง function ไปให้ Blood | ไม่ได้ | กลายเป็น `.Function` ที่ไม่มีข้อมูล และส่งกลับเข้า Lua ไม่ได้ `vm.blood:1737`, `:1761` |
| `test("ชื่อ", function)` และ `expect` | เขียนเพิ่ม | เขียนเป็น Lua ในส่วนนำ (prelude) ใช้ `pcall` แล้วส่งแค่ผลลัพธ์ให้ host |
| `bru.getVar`, `req.setHeader` | เขียนเพิ่ม | `register_fn` ได้แค่ชื่อ global ชั้นเดียว `vm.blood:2136` ต้องห่อด้วย prelude |
| host function เรียกเครือข่าย (`bru.sendRequest`) | ได้ในซอร์ส + ต้องลอง | `Host` เป็น service ธรรมดา `types.blood:206` layer ของเรามี `needs` ได้ · `call_host` เรียกแบบรอผล `stdlib.blood:445-490` จึงต้องรันนอก thread ของหน้าจอ |
| จำกัดสคริปต์วนไม่จบ | ได้ | `Limits` 10 ล้าน step, 64 MiB `types.blood:47` · ไม่มี API ยกเลิกกลางคัน |
| เลขบรรทัดตอน error | ได้แค่ syntax error | `lexer.blood:88` · error ตอนรันไม่มีบรรทัด ◆ |
| ภาษา | Lua 5.1 บางส่วน | ไม่มี coroutine, `require`, `io`, `os`, `debug` (README) |

### 2.4 ส่วนอื่น

| เรื่อง | สถานะ | หลักฐานและข้อจำกัด |
|---|---|---|
| `sql.sqlite` | ได้ | เขียนด้วย Blood ล้วน (`pkg/bsqlite`) มี WAL, transaction, migration · เวลาใน SQL หยุดนิ่งจนกว่าจะตั้ง แต่ `sql.sqlite` ตั้งให้ |
| `watch` | ได้ | FSEvents ทั้ง tree ต่อ 1 stream ไม่มีไฟล์ C (`std/sys/pal/watch/darwin.blood`) · ต้อง `Watch.close` ทุกทาง |
| `git` | อ่านอย่างเดียว | ไม่มี network และเขียน (README) · clone/commit/push เรียกคำสั่ง `git` ของเครื่อง |
| เปิด process | ได้ | `std.sys.Process.run`, `spawn_io`, `spawn_stdin` (`std.sig:6113-6172`) |
| terminal ในแอป | ได้ | `pkg/pty` (มี `pty.c` ของ Blood) + `ui.terminal` แม่แบบ `apps/bterm` |
| dialog, badge, แจ้งเตือน, Keychain | ได้ | `pkg/ui/desktop` · แจ้งเตือนต้องรันจาก `.app` · `open_url` รับแค่ https/http/mailto `desktop/desktop.blood:94` |
| gRPC แบบอ่าน `.proto` ตอนรัน | เขียนเพิ่ม (L) | มีตัวอ่านแล้ว: `proto.gen.parse_proto` `pkg/proto/gen/parse.blood:617`, `build_schema` `api.blood:28`, `build_schema_from_descriptor` `descriptor.blood:964` (ใช้กับ reflection ได้) · ส่งไบต์ดิบ: `Channel.unary` `pkg/grpc/client.blood:263` · **ต้องเขียน**: แปลง JSON ↔ protobuf ตาม schema และ reflection client |
| `image` | ได้ | PNG, JPEG, GIF, WebP, BMP, QOI, PPM, TGA, TIFF · SVG เป็น package `svg` (ยังไม่ได้ตรวจ) · สูงสุด 256 รูปต่อหน้าต่าง |
| `syntax` | บางภาษา | มี JSON, JS/TS, YAML/TOML, Shell, Python, SQL, C ฯลฯ · **ไม่มี XML, HTML, Lua, GraphQL, `.bru`** ต้องเขียน (M) |
| `yaml` | ต้องลอง | มี parse/emit แต่ README ไม่ได้บอกว่าเก็บ comment และรูปแบบเดิมไว้ อย่าใช้ emit ทั้งไฟล์ก่อนพิสูจน์ (เกณฑ์เสร็จข้อ 1 ใน goals) |
| `jwt`, OAuth1 แบบ RSA ◆ | บางส่วน | มี HS256/384/512, EdDSA · **RS*, PS*, ES* ไม่มี** (`pkg/jwt/README.md:39`) · Security.framework มี API ลงลายเซ็นแต่ยังไม่ได้ตรวจ |

### 2.5 ทำเป็นแอป macOS

| เรื่อง | สถานะ | หลักฐาน |
|---|---|---|
| สร้าง `.app` + icon | เขียนเพิ่ม (S) | `blood build` ได้แค่ binary · แม่แบบ `apps/bterm/scripts/package-mac.sh` icon `:379-426`, Info.plist `:428-452` |
| เซ็นชื่อ | ได้ | สคริปต์เดียวกัน `:229-265` ad-hoc / Developer ID · ไม่มีขั้น notarize |
| `bruno://` ◆ | เขียนเพิ่ม + ต้องลอง | ใส่ `CFBundleURLTypes` ใน plist ได้ แต่ `pkg/ui/mac` ไม่มีตัวรับ URL (พบแค่ `kAEQuitApplication`) ต้องสร้างด้วย `objc.class_builder` |
| เวลาและ RAM ที่ใช้ compile | **ไม่มีหลักฐานสำหรับแอปขนาดนี้** | มีตัวเลขเดียว: compiler build ตัวเองบน macOS arm64 6 core ใช้ 12.2-13.1 GiB, 431 วินาที (`.github/workflows/ci.yml:2124-2128`) เป็นงานใหญ่มาก ใช้เป็นเพดานเตือน ไม่ใช่ค่าคาดการณ์ |

### 2.6 หลาย agent พร้อมกัน

| เรื่อง | ข้อเท็จจริง | หลักฐาน |
|---|---|---|
| แบ่ง package | `workspace.blood` `Workspace { members: ["app", "pkg/*"] }` · `grants` อยู่ไฟล์นี้ | `guide/packages.md:31-42` |
| git worktree | รองรับ แต่ละ checkout มี store ของตัวเองใน `~/.cache/blood/v1/ws/<key>/` ไม่ต้องตั้ง `--db` เอง | `docs/compiler-workflow.md:6-16`, `:106-122` |
| cache ที่ใช้ร่วมกัน | package ที่ดึงมา `v1/pkgs/` และ object `objs/` · ล้างเองเมื่อเกิน 10 GiB | ไฟล์เดียวกัน `:117-124` |
| `blood check` สองตัวใน checkout **เดียวกัน** | มี lock และมีการลองใหม่เมื่ออีกตัวเขียนก่อน แต่ยังไม่ได้พิสูจน์ | `compiler/drive/test_run/exec/entry.blood:524` |
| RAM เมื่อรันพร้อมกัน | จำนวน worker คิดจาก RAM ทั้งเครื่อง **ต่อ process**: codegen = min(core, RAM/3), check = min(core, RAM/2) → 16 GB ได้ 5 และ 8 ต่อหนึ่งคำสั่ง สองคำสั่งพร้อมกันจึงจองเกิน | `compiler/drive_core/host.blood:394-420` |
| คุมจำนวน worker | `BLOOD_JOBS=N` | `guide/perf.md:38` |
| repo ปัจจุบัน | `bruno-blood` **ยังไม่มี commit** จึงเปิด worktree จาก `main` ไม่ได้ | `git log` |

ข้อเสนอ: 1 agent = 1 worktree = 1 โฟลเดอร์ package · ใช้คิวเดียวทั้งเครื่องสำหรับ `blood check/test/build` และตั้ง `BLOOD_JOBS=3` จนกว่า T3 จะวัดค่าจริง · `workspace.blood`, `package.lock` และ `main` ให้ผู้ประสานงานแก้คนเดียว

## 3. TLS ของ macOS (ตรวจละเอียดตามคำตัดสินใจใหม่ของ user)

### 3.1 จาก Blood เรียก framework ได้ทางไหน และทางไหนต้องมีไฟล์ C

| กลไก | ต้องมีไฟล์ C/ObjC ของเรา | หลักฐาน | ใช้ทำอะไรในงานนี้ |
|---|---|---|---|
| `extern service` + `Link { frameworks: [...] }` | **ไม่ต้อง** | ของจริง: `pkg/blas/cblas/package.blood` ผูก Accelerate โดยไม่มี `c_sources` · `guide/ffi.md:3-7` | เรียก `nw_*`, `sec_*`, `Sec*`, `CF*`, `dispatch_*` ซึ่งเป็น C ทั้งหมด |
| `@objc_block("once" / "repeatable")` | **ไม่ต้อง** compiler สร้าง block ให้ | `guide/ffi.md:20` · ตัวอย่างใน `pkg/objc/README.md` ส่ง block ให้ **method ObjC** และรันบน thread อื่น · กฎใน `compiler/check/foreign.blood:172-190` | handler ของ `nw_connection_*` |
| `@c_fn` + `@c_symbol` → `CFn` | **ไม่ต้อง** | ของจริง: `std/sys/pal/watch/darwin.blood` (FSEvents เรียก callback จาก thread ของระบบ) · `apps/bbat/io_pager.blood:157` | callback ของ Secure Transport, ตัวกั้นตอนปิด queue |
| dispatch queue | **ไม่ต้อง** | `dispatch_queue_create`, `dispatch_sync_f`, `dispatch_release` ใน `darwin.blood` ตัวเดียวกัน · `pkg/objc/main_thread.blood:33-39` | queue แบบ serial ต่อการเชื่อมต่อ |
| `@objc`, `@objc_class`, `class_builder` | **ไม่ต้อง** | `pkg/objc/class_builder.blood` | เฉพาะถ้าใช้ NSURLSession ที่ต้องมี delegate |
| `@indirect` (เรียกผ่าน address) | ไม่ต้อง แต่อาจต้อง `std.Unsafe` | `guide/ffi.md:18` · `std.Unsafe` จ่ายได้จาก `main` ที่ตรงกับ `entry` เท่านั้น | เรียก completion block ที่ระบบส่งมา (เลี่ยงได้ ดู 3.4) |
| `@export` | — | ใช้ให้ C เรียกเรา | ไม่จำเป็น |
| `c_sources: ["x.m"]` | **ต้อง** | วิธีของ `pkg/ui`, `pkg/ui/desktop` (`keychain_darwin.m`), `tls.openssl` (`tls_shim.c`) | ทางสำรอง ต้องขออนุญาต user |

กติกาที่ผิดง่าย
- block จับได้เฉพาะค่า `Copy` ห้ามจับ `str`, slice, ตัวแปร `mut` (`compiler/check/vals_tests.blood:382-420`)
- callback รันบน thread ของระบบ ให้ทำแบบ `darwin_fs_event`: เขียน record ขนาดคงที่ลง pipe แล้วจบ ไม่จองหน่วยความจำ ไม่ถือ lock
- อ่านหน่วยความจำของ C โดยไม่ใช้ `std.Unsafe`: ประกาศ `memcpy` รับ `@ptr mut dst: [u8]` แบบ `apps/bpm/procs/windows.blood:182`
- ทุก symbol ต้องอยู่ใน `ffi.symbols` รวม `"_Block_copy"` และผู้ใช้ package ต้องใส่ `allow_ffi: true`
- ตัวอย่างใน README ของ `objc` บอกว่า `blood check` เปล่า ๆ จาก package ภายนอกจะเจอการปฏิเสธ `std.Unsafe` 7 จุดใน `class_builder.blood` ให้ check ที่ `main.blood` หรือใช้ `blood build`

### 3.2 เทียบ 4 ทาง

| | **Network.framework** | Secure Transport | CFStream | NSURLSession |
|---|---|---|---|---|
| ไฟล์ C ของเรา | ไม่ต้อง (ต้องลอง T1) | ไม่ต้อง มีแม่แบบ callback ชนิดเดียวกันแล้ว | ไม่ต้อง | ไม่ต้อง แต่ต้องสร้าง class ตอนรันและเรียก completion block |
| TLS 1.2 | ได้ | ได้ | ได้ | ได้ |
| TLS 1.3 | **ได้** `SecProtocolTypes.h:62` | **header ระบุแค่ TLS 1.0-1.2** `SecureTransport.h:33` | เอกสาร header ผูกกับ Secure Transport `CFSocketStream.h:47-73` → ไม่ควรหวัง 1.3 | ได้ (มีช่องรายงานรุ่น `NSURLSession.h:2135`) |
| client certificate | ได้ `sec_protocol_options_set_local_identity` `SecProtocolOptions.h:102` | ได้ `SSLSetCertificate` | ได้ผ่าน SSLContext | ได้ผ่าน delegate |
| ปิดตรวจ cert เฉพาะเซิร์ฟเวอร์ | ได้ `…set_peer_authentication_required` `:575` หรือ verify block `:767` | ได้ `kSSLSessionOptionBreakOnServerAuth` | ได้ | ได้ผ่าน delegate |
| CA เพิ่มเอง | ได้ ตรวจเองด้วย `SecTrustSetAnchorCertificates` | ได้ ฟังก์ชันเดียวกัน | ได้ | ได้ผ่าน delegate |
| proxy CONNECT | ได้ในตัว `proxy_config.h:175`, SOCKS5 `:194` (macOS 14+) | ได้ เพราะใช้ fd ของเรา เขียน CONNECT เอง | ได้ | ได้ |
| ใช้ fd ที่เราต่อเอง | **ไม่ได้** (ฟังก์ชันที่รับ socket มีใน library แต่ไม่อยู่ใน header = ห้ามใช้) | ได้ | ได้ | ไม่ได้ |
| ALPN `h2` | ได้ `:321` | ได้ `SSLSetALPNProtocols` | ยังไม่ได้ตรวจ | จัดการ HTTP/2 เอง |
| อ่าน cert, รุ่น, cipher มาแสดง | ได้ `SecProtocolMetadata.h:125`, `:156`, `:206` | ได้ `SSLCopyPeerTrust` | ได้ | ได้ |
| เวลา DNS/TCP/TLS | ได้จาก establishment report | วัดเอง | วัดเอง | มี metrics |
| ต่อกับ `http.Tls` ของ Blood | ได้ โดยใช้ token แทน fd | ได้ตรงที่สุด | ได้ | **ไม่ได้** เป็น HTTP client ทั้งตัว คุม header/Host/ลำดับไม่ได้ครบ |
| สถานะของ Apple | แนะนำ | เลิกแนะนำตั้งแต่ 10.15 "No longer supported" | ตัวสร้างคู่ stream เลิกแนะนำ `CFSocketStream.h:382` | แนะนำ |

ตรวจแล้วว่า symbol ทุกตัวที่อ้างของ Network และ Security มีอยู่ใน `.tbd` ของ SDK 27.0 · NSURLSession ในแอปที่เป็น bundle มีกฎ App Transport Security ด้วย (ความรู้ทั่วไป ยังไม่ได้ตรวจในเครื่องนี้)

**ข้อเสนอ: ใช้ Network.framework** เพราะเป็นทางเดียวที่ได้ทั้ง 1.2 และ 1.3 พร้อมคุมระดับไบต์ · Secure Transport เป็นแผนสำรองเฉพาะ TLS 1.2

### 3.3 ช่องเสียบใน Blood

- `service http.Tls` `pkg/http/tls_service.blood` มี 7 ฟังก์ชัน: `connect`, `connect_start`, `handshake_within`, `read_within`, `write_some_within`, `peer_info`, `close` · รับ "raw socket descriptor **or opaque transport token**" → token คือเลขช่องของ `nw_connection` ที่เราเตรียมไว้
- `http.tls.Live` (`pkg/http/tls/native_tls/{provider,slots,transport}.blood` รวมราว 1,900 บรรทัด) คือแม่แบบของ layer: ตารางช่องมี generation, timeout, close ซ้ำได้
- `tls.Tls` (`pkg/tls/service.blood`) เป็นคนละช่อง: เป็น TLS ที่ไม่แตะ socket ป้อน ciphertext เอง ซึ่ง Network.framework ทำแบบนั้นไม่ได้ `tls.openssl` เสียบช่องนี้ และมีเฉพาะ Linux กับ TLS 1.3
- `TlsConnectConfig` มีแค่ `server_name`, `alpn_h2`, `timeout_ms` ไม่มี client cert/insecure/CA/proxy → เก็บไว้ในข้อมูลของ token ฝั่งเรา

| ใช้กับ | ต่ออย่างไร |
|---|---|
| HTTP/1.1 | `HttpStream.open_tls(stream, …)` `stream_client.blood:1365` ใช้ได้ทันที (ชื่อจาก `peer_info` ต้องตรงกับ host ใน URL `:1251-1255`) · ตัวส่งของเราเองอ่าน/เขียนผ่าน `http.Tls` โดยตรง |
| HTTP/2 | ขับ `H2Conn` เองบน `http.Tls` · `H2Socket.connect` ใช้ไม่ได้ เพราะรับ `tls.TrustStore` และเรียก `pkg/tls` ตรง `h2/socket.blood:37` |
| WebSocket | ขับ `WsClient` เอง (`tx_view`, `consume_tx`, `receive`) หรือส่ง `Socket.from_fd` จาก `std.sys.Unix.pair` แล้วปั๊มข้อมูล |
| gRPC | `grpc.Channel` ผูกกับ `H2Socket` → เขียน channel เองจากส่วนที่ไม่แตะ socket: `grpc.request_headers` `protocol.blood:94`, `CallState` `stream.blood:37` + `H2Conn` (L) |

### 3.4 แบบที่เสนอสำหรับ package `mactls` (Blood ล้วน + framework ของเครื่อง)

1. `nw_parameters_create_secure_tcp(block ตั้งค่า TLS, block ว่างสำหรับ TCP)` ใช้ block ว่างของเราเอง จะได้ไม่ต้องอ่านค่าคงที่ global ของ C
2. ตั้ง min/max version, server name, ALPN, identity ใน block แรก
3. handler ของ state และ receive เขียน record คงที่ (ชนิด, pointer ที่ retain แล้ว, จบหรือยัง, error) ลง pipe · ฝั่ง Blood ใช้ `poll` รอ จึงได้ timeout และยกเลิกฟรี
4. อ่านข้อมูล: `dispatch_data_create_map` คืน pointer กับขนาดผ่าน out-param แล้ว `memcpy` เข้า buffer ของเรา · ส่ง: `dispatch_data_create` ด้วย destructor `NULL` (ระบบคัดลอกให้)
5. ขอรับทีละครั้ง และขอครั้งใหม่เมื่อผู้อ่านใช้ของเดิมหมด จะได้ไม่กิน RAM กับ response ใหญ่
6. ตรวจ cert: ปกติใช้การตรวจของระบบ · ถ้ามี CA เพิ่ม: ปิดการตรวจอัตโนมัติ แล้วดึง chain มาตรวจด้วย `SecTrustEvaluateWithError` **ก่อนส่งไบต์แรกของ HTTP** วิธีนี้ไม่ต้องเรียก completion block ของระบบ
7. CA เพิ่ม + CA ของเครื่อง: `SecTrustSetAnchorCertificatesOnly(false)` (`SecTrust.h:307-316`)
8. client cert: `.pfx` → `SecPKCS12Import` พร้อม `kSecImportToMemoryOnly` (macOS 15+) **ถ้าไม่ใส่ ค่าเริ่มต้นจะเก็บลง keychain ของผู้ใช้** · PEM → `SecCertificateCreateWithData` + `SecKeyCreateWithData` + `SecIdentityCreate` (`SecIdentity.h:67`) ต้องแกะ PKCS#8 เอง และ PEM ที่เข้ารหัสต้องเขียนตัวถอดเพิ่ม
9. ปิด: `nw_connection_cancel` → รอ state cancelled → `dispatch_sync_f` เป็นตัวกั้น → ปล่อย block และปิด pipe ลำดับนี้กัน callback เขียนลง fd ที่ถูกใช้ใหม่

ข้อจำกัดที่ยังเหลือ: TLS 1.0/1.1 ถูกเลิกแนะนำใน header (ยังไม่รู้ว่าใช้ได้จริงไหม) · `Network.framework` ทำ DNS เอง · macOS อาจถามสิทธิ์เข้าถึงเครือข่ายในวงเดียวกันเมื่อเรียก LAN (ความรู้ทั่วไป ต้องลอง)

## 4. การทดลองก่อนเริ่มงานใหญ่ (เรียงตามความเสี่ยงที่จะทำให้แผนพัง)

| # | พิสูจน์อะไร | วิธีลองที่เล็กที่สุด | ผ่านเมื่อ | ถ้าไม่ผ่าน |
|---|---|---|---|---|
| T1 | TLS ของ macOS โดยไม่มีไฟล์ C | ดูขั้น T1a-T1f ด้านล่าง | พิมพ์ `0x0303` และ `0x0304` | ถาม user ข้อ Q1 |
| T2 | code editor วาดเอง | หน้าต่างเดียว: JSON 10,000 บรรทัด + บรรทัดยาว 1 MB, สีจาก `syntax`, พิมพ์ `กั้ น้ำ ปู่ที่` ด้วยแป้นไทยและ IME ญี่ปุ่น, เลือก, copy, undo | cursor ตรงวรรณยุกต์, เลื่อนไม่กระตุก | ลดความสามารถ editor หรือแยกช่องแก้กับช่องดู |
| T3 | เวลา/RAM compile | แอปเปล่าที่ import `ui`, `ui.app`, `ui.desktop`, `http`, `lua`, `sql.sqlite`, `grpc` วัด `check`, `build --dev`, `build` ด้วย `/usr/bin/time -l` แล้วลอง check 2 worktree พร้อมกัน | รู้ RAM สูงสุดและค่า `BLOOD_JOBS` ที่เครื่องไม่ค้าง | เหลือ compile ทีละ agent |
| T4 | งานเครือข่ายเบื้องหลังปลุกหน้าจอ | worker เขียน pipe → `Shell.fd` (`pkg/ui/app/sinks.blood:238`) แสดงตัวเลขวิ่ง + ปุ่มยกเลิก | หน้าจอลื่นระหว่างโหลด 100 MB | ใช้ `blood_ui_post_event` แบบ `apps/bterm/main.blood:39` |
| T5 | Lua host | prelude `bru`/`req`/`res`/`test`/`expect` สั้น ๆ + `bru.sendRequest` ไป localhost | ผลเทสต์กลับมาครบ, JSON `null` กับ `[]` ไม่หาย | ปรับรูปแบบ API ใน goals |
| T6 | เปิด-บันทึก `.yml` เหมือนเดิม | อ่านแล้ว emit ไฟล์ตัวอย่างที่มี comment | ไบต์ตรง | แก้เฉพาะช่วงไบต์ที่เปลี่ยน |
| T7 | `.app`, `bruno://`, เมนูแถบ | แอปเปล่า + สคริปต์แบบ `bterm` + handler จาก `class_builder` | เปิดลิงก์แล้วแอปได้ข้อความ | ถาม Q3 |

**ขั้นของ T1** (โฟลเดอร์ทดลองแยก ใช้ cert ทดสอบที่สร้างเอง ไม่ใช้ token จริง)
- **T1a** ไม่แตะเครือข่าย: ส่ง block ชนิด `fn(u64) -> ()` เข้า `nw_parameters_create_secure_tcp` แล้วดูว่าถูกเรียก — ข้อนี้ตอบว่า "ไม่ต้องมีไฟล์ C" จริงไหม ใช้โค้ดราว 60 บรรทัด
- **T1b** เปิดเซิร์ฟเวอร์ในเครื่อง 2 ตัวด้วย `/opt/homebrew/bin/openssl s_server` ตัวหนึ่ง `-tls1_2` อีกตัว `-tls1_3` ใส่ `-www` แล้วส่ง `GET /` แบบปิดตรวจ cert · พิมพ์รุ่นจาก `sec_protocol_metadata_get_negotiated_tls_protocol_version`
- **T1c** เปิดตรวจ cert กลับ → ต้องล้มเหลว · ใส่ CA ทดสอบ → ต้องผ่าน · host ผิดชื่อ → ต้องล้มเหลว (สำคัญ: กันบั๊กที่ปิดตรวจโดยไม่ตั้งใจ)
- **T1d** client cert: `s_server -Verify 1` กับ `.pfx` แล้วดูว่า keychain ไม่มีรายการใหม่
- **T1e** ห่อเป็น layer `http.Tls` แล้วใช้ `HttpStream.open_tls`
- **T1f** ผ่าน proxy CONNECT, ALPN `h2`, ยกเลิกกลางทาง 1,000 รอบโดย fd และ RAM ไม่เพิ่ม
- ถ้า T1a ไม่ผ่านเพราะ compiler ไม่รับ block กับฟังก์ชัน C ให้ลอง Secure Transport ด้วย `@c_fn` (อ่าน/เขียน fd ตรง) เพื่อรู้ว่าอย่างน้อย TLS 1.2 ไม่ต้องมีไฟล์ C

## 5. รายละเอียดที่พลาดง่าย

- `HttpStream` และ `ClientFetch` ปฏิเสธ `http://` และ IP ภายในเป็นค่าเริ่มต้น ต้องตั้ง `allow_http` และ `allow_private_ips` (`stream_client.blood:52`, `client/live.blood:24`)
- ค่าเริ่มต้น timeout: connect 10 วิ, headers 30 วิ, รวม 60 วิ, idle 30 วิ และ body ≤ 8 MiB · 0 = ปิด ค่าของ Bruno ต้องตั้งเอง
- `ui.VList` และ `scroll_to` ใช้หน่วย 1/64 จุด · `StyleId` ใช้ข้ามเฟรมไม่ได้ · `v.canvas` วาดได้ 256 เส้น (`pkg/ui/README.md:252-258`)
- `v.on_input` ได้คีย์ก่อนช่องข้อความ และ `v.key` ได้หลังสุด (`README.md:259-268`)
- mock server: param ชื่อต่างกันที่ตำแหน่งเดียวกันเปิดไม่ได้, path ท้ายจุดได้ 404, param ไม่ถอด `%xx`, handler ช้าค้างทั้ง server (`buku/.claude/knowledge/blood/router-limits.md`)
- layer ที่ส่งไป worker ต้อง `shareable`, `priv fn` ชื่อซ้ำทั้ง namespace ไม่ได้ (`buku/.claude/knowledge/blood/layer-errors.md`)
- บทเรียนของ buku มาจากรุ่น 0.0.23 ยังไม่ได้ยืนยันกับ 0.0.26
- regex: `\w` และ `\b` นับสระไทยไม่เหมือน Python (`regex-vs-python.md`)
- LICENSE ของ Blood เป็น MIT คัดลอกแม่แบบได้ แต่ต้องเก็บข้อความลิขสิทธิ์

**วิธีตรวจว่าเหมือนต้นแบบ** (ห้ามใช้ข้อมูลจริง)
- HTTP: เซิร์ฟเวอร์บันทึกไบต์ดิบ รับจาก Bruno และจากเรา แล้ว diff (ลำดับ header, ตัวพิมพ์, Host, body)
- TLS: ชุด T1b-T1f เป็นเทสต์ถาวร · หน้าจอ: screenshot แบบ headless เทียบกับภาพของ Bruno

## 6. ชิ้นงานที่เสนอ (ฐานเท่านั้น ฟีเจอร์อยู่ในไฟล์สำรวจอื่น)

| ชิ้น | ทำอะไร | โฟลเดอร์ | รอ | ความยาก | เสร็จเมื่อ |
|---|---|---|---|---|---|
| B0 | commit แรก, `workspace.blood`, แก้ `goals.md`/`CLAUDE.md` เรื่อง TLS, คิว compile | ราก repo | — | ง่าย | เปิด worktree ได้, check ผ่าน |
| B1 | ทดลอง T1a-T1d | `spikes/mactls/` | B0 | ยากมาก: FFI, thread, อายุหน่วยความจำ | ผลทุกขั้นบันทึกไว้ |
| B2 | layer `http.Tls` จาก Network.framework + T1e-T1f | `pkg/mactls/` | B1 | ยากมาก | เทสต์ 1.2/1.3/CA/client cert/proxy ผ่าน |
| B3 | ตัวส่ง HTTP/1.1 ของเรา, proxy ของ `http://`, timeline, ยกเลิก | `pkg/wire/` | B0 | ยาก: ต้องตรงระดับไบต์ | diff กับ Bruno ตรง |
| B4 | HTTP/2, WebSocket, gRPC channel บน `http.Tls` | `pkg/wire2/` | B2 | ยาก | คุยกับเซิร์ฟเวอร์ทดสอบได้ |
| B5 | ทดลอง T2 แล้วทำแกน code editor | `pkg/editor/` | B0 | ยากมาก | ชุดภาษาไทยและไฟล์ใหญ่ผ่าน |
| B6 | สีของ XML, HTML, Lua, GraphQL, `.bru`, `{{var}}` | `pkg/hilite/` | B0 | ปานกลาง | เทสต์ต่อภาษา |
| B7 | Lua host + prelude (T5) | `pkg/script/` | B0 | ปานกลาง | API ใน goals ทำงาน |
| B8 | วัด compile (T3) | `spikes/compile/` | B0 | ง่าย | ได้ค่า `BLOOD_JOBS` |
| B9 | `.app`, `bruno://`, เมนู (T7) | `tools/mac/`, `pkg/macapp/` | Q2, Q3 | ปานกลาง-ยาก | เปิดจาก Finder ได้ |
| B10 | gRPC จาก `.proto`/reflection, JSON ↔ protobuf | `pkg/dynproto/` | B4 เฉพาะตอนยิงจริง | ยาก | แปลงไป-กลับตรง |

ลำดับ: B0 → B8, B1, B5 (ทดลองก่อนทุกอย่าง) → ที่เหลือ

## 7. คำถามถึง user

- **Q1 (ถามเฉพาะเมื่อ T1a ไม่ผ่าน)**: อนุญาตไฟล์ Objective-C เล็ก ๆ หนึ่งไฟล์สำหรับ TLS ไหม — ก) อนุญาต **(แนะนำ)** ได้ครบทุกอย่าง · ข) ไม่อนุญาต ใช้ Secure Transport ได้แค่ TLS 1.2 · ค) TLS 1.2 ใช้ของ macOS และ 1.3 ใช้ของ Blood ซึ่งยังไม่ผ่านการตรวจความปลอดภัย
- **Q2**: ใช้ shell script สร้าง `.app` ได้ไหม (ไม่ถูกรวมในแอป) — ก) ได้ **(แนะนำ)** ปรับจากของ `bterm` · ข) เขียนเป็นโปรแกรม Blood
- **Q3**: กติกาที่ผ่อนให้ TLS ครอบคลุมการเรียก AppKit ผ่าน `pkg/objc` (ไม่มีไฟล์ C) เพื่อ `bruno://` และเมนูบนแถบ macOS ด้วยไหม — ก) ได้ **(แนะนำ)** · ข) ไม่ได้ ใช้เมนูในหน้าต่างและตัด `bruno://`
- **Q4**: เมื่อเปลี่ยนไปใช้ TLS ของ macOS แล้ว ยังห้ามใช้ token จริงไหม — แนะนำให้ห้ามต่อจนกว่า B2 ผ่าน T1c และมีคนตรวจ เพราะ crypto ส่วนอื่น (`std.crypto`, การเก็บค่าลับ) ยังเป็นของ Blood

## 8. ยังไม่ได้ตรวจ

- ทุกข้อที่ต้อง compile/รัน รวมถึงว่า compiler รับ `ObjcBlock` เป็นพารามิเตอร์ของฟังก์ชัน C ธรรมดาหรือไม่ (มีหลักฐานแค่กับ method ObjC)
- `set_peer_authentication_required(false)` มีผลกับฝั่ง client จริงไหม (header บอกว่า client เริ่มต้นเป็น true แต่ไม่ได้ยืนยันพฤติกรรม)
- `pkg/svg`, `pkg/md`, `pkg/mermaid`, `pkg/diff`, `pkg/fuzzy`, `pkg/xml` ลึกกว่า README, upload แบบ stream, public suffix list, การลงลายเซ็น RSA/ECDSA ผ่าน Security.framework
- `blood check` สองตัวใน checkout เดียวกันชนกันหรือไม่ในทางปฏิบัติ
- Linux และ Windows (user ตัดสินใจแล้วว่า macOS อย่างเดียวก่อน)
