# S1 รัน A: Blood ใช้ TLS ของ macOS ได้ แต่ Network.framework ใช้ CPU เกินเกณฑ์

## สรุป
- Blood เรียก Network.framework ได้โดยไม่มีไฟล์ C หรือ Objective-C ของเรา T1a ถึง T1f ผ่านหมด ยกเว้น proxy ที่ผ่านบางส่วน
- **Network.framework** ได้ req/s 87-93% ของ oha (ผ่านเกณฑ์ 80%) แต่ใช้ CPU ต่อ request 1.51-2.21 เท่า (เกินเกณฑ์ 1.5 เท่า)
- **Secure Transport บน socket ของเราเอง** ได้ req/s 1.02-1.21 เท่าของ oha และใช้ CPU 0.48-0.60 เท่า แต่ได้สูงสุดแค่ TLS 1.2
- ตัวเลขความเร็วทั้งหมดมาจาก Apache 2.4.67 / LibreSSL 3.3.6 ที่ TLS 1.2 **ความเร็ว TLS 1.3 ยังไม่ได้วัด**

## หน้าต่าง "Proxy Authentication Required"
- ตรงกับการทดสอบของผม 2 ครั้ง (ประมาณ 15:50 และ 16:39) ผมไม่เห็นหน้าจอเอง จึงเทียบจากเวลาและ log
- **จุดที่เกิด:** `nw_connection_start` บน connection ที่ privacy context มี proxy จาก `nw_proxy_config_create_http_connect` แล้ว proxy ตอบ 407 โดยยังไม่ได้ตั้ง login
- **ฝั่งแอปเห็น:** connection ค้างที่ `preparing` ไม่มี event หรือ error จนหมดเวลา 5 วินาทีของเราเอง
- **ถ้าตั้ง login ไว้ก่อน** ด้วย `nw_proxy_config_set_username_and_password`: framework ส่ง CONNECT แบบไม่มี login ก่อน ได้ 407 แล้วส่งใหม่พร้อม login และจบเองโดยไม่ค้าง แต่ยืนยันไม่ได้ว่าไม่มีหน้าต่างขึ้นในรอบนั้น
- หยุด proxy ตัวนั้นแล้ว และลบเคส 407 ออกจากสคริปต์ ถ้าหน้าต่างยังค้างอยู่ กด Cancel ได้ ไม่ต้องใส่รหัส
- ไม่ได้แตะค่า proxy ของระบบหรือ keychain

## คำตอบทีละข้อ
| ข้อ | ผล | หลักฐาน |
|---|---|---|
| T1a | ได้ | `tls block called: true`, `tcp block called: true` |
| T1b | ได้ | เซิร์ฟเวอร์ 1.2 ได้ `tls=0x0303 cipher=0xc02c`, เซิร์ฟเวอร์ 1.3 ได้ `tls=0x0304 cipher=0x1302` |
| T1c | ได้ | ปฏิเสธ unknown CA (`-25318`), ชื่อ host ผิด (`-67602`) และหมดอายุ (`-67818`) ทั้ง TLS 1.2 และ 1.3 โดยส่ง request ให้ framework ก่อน handshake แล้วเซิร์ฟเวอร์ก็ไม่เห็น GET เลย ส่วนเคสควบคุมเห็นทุกครั้ง |
| T1d | ได้ | `.p12` ทั้งแบบ AES-256 และแบบ legacy ใช้ได้ keychain ก่อนและหลังเท่ากัน (90 รายการ, identity 0) |
| T1e | ได้ | GET และ POST 2 MB ผ่าน `HttpStream.open_tls` ได้ status 200 ส่วน CA ผิดและชื่อผิดถูกปฏิเสธ |
| T1f ALPN | ได้ | `alpn=h2` (แค่ตกลง protocol ยังไม่ได้ส่ง request แบบ h2) |
| T1f proxy | บางส่วน | ดูหัวข้อถัดไป |
| T1f cancel | ได้ | 1,000 และ 20,000 รอบ: descriptor 4-6 จบที่ 4, thread 5-7, footprint 5.4-5.8 MB, `leaks` = 0 |
| ไม่ส่งซ้ำ | ได้ | POST 8 MB เจอ timeout 40 ครั้ง เซิร์ฟเวอร์นับได้ 1 request และ body 8,388,608 bytes พอดี |

**proxy ของ Network.framework**
- ชื่อ host ปกติใช้ได้ ตรวจ certificate ใน tunnel ได้ และไม่แอบต่อตรงเมื่อ proxy ล่ม (`1:61`) หรือตอบ 403 (`1:57`) แต่แอปไม่เห็นรหัส 403
- **`localhost` และ `127.0.0.1` ข้าม proxy ไปต่อตรงเงียบ ๆ** แม้ตั้ง match domain แล้ว กระทบคนที่ดัก request ของเซิร์ฟเวอร์ในเครื่อง

**พฤติกรรมที่ S8 ต้องรู้**
- certificate ที่ถูกปฏิเสธมาเป็น state `waiting` ไม่ใช่ `failed` ต้องถือว่าจบแล้วสั่ง cancel เอง
- ใน TLS 1.3 client ขึ้น `ready` ได้ก่อนที่เซิร์ฟเวอร์จะปฏิเสธเพราะไม่มี client certificate

## ความเร็ว
body 1 KB, keep-alive, รอบละ 5 วินาที ค่ากลางจาก 3 รอบสลับลำดับใต้ `tools/queue.sh` CPU คือ user+sys ทั้ง process จาก `/usr/bin/time -l` รวม handshake

| conns | client | req/s | เทียบ oha | CPU/request | เทียบ oha | context switch/request | RAM สูงสุด |
|---|---|---|---|---|---|---|---|
| 1 | oha | 12,628 | | 13.6 µs | | 3.04 | 34.5 MB |
| 1 | Network.framework | 11,709 | 0.93 | 30.4 µs | **2.21** | 5.03 | 10.9 MB |
| 1 | Secure Transport | 15,383 | 1.21 | 7.8 µs | 0.57 | 1.04 | 9.5 MB |
| 50 | oha | 50,541 | | 18.0 µs | | 1.26 | 105.8 MB |
| 50 | Network.framework | 43,807 | 0.88 | 27.2 µs | **1.51** | 2.07 | 16.5 MB |
| 50 | Secure Transport | 53,087 | 1.02 | 8.7 µs | 0.48 | 0.17 | 13.0 MB |
| 500 | oha | 48,753 | | 16.7 µs | | 0.48 | 135.2 MB |
| 500 | Network.framework | 42,932 | 0.87 | 33.0 µs | **1.95** | 2.39 | 51.3 MB |
| 500 | Secure Transport | 51,656 | 1.06 | 10.2 µs | 0.60 | 0.17 | 38.6 MB |

- **คอขวด:** ที่ 50 และ 500 connection Apache ใช้ 7-8 จาก 10 core ตอนวัด oha และ Secure Transport สองตัวนี้จึงติดที่เซิร์ฟเวอร์ ส่วน Network.framework ติดที่ตัวเอง (Apache ใช้ราว 5 core) สัดส่วน 0.87-0.88 จึงดูดีเกินจริง กับ Apache config ก่อนหน้าที่ 50 connection ได้ราว 0.73
- **malloc ต่อ request หลัง warm-up (ทั้ง process, โดยประมาณ):** Network.framework 18.5, Secure Transport 2.0, โค้ดของเราเอง 0 ทั้งคู่ ของ oha ไม่ได้นับ

**ทำไม Network.framework แพง**
- 82-83% ของเวลาที่ใช้ CPU อยู่ใน queue ของ Apple (`com.apple.network.connections` และ `connection-N`) ที่ 50 connection งานนี้กินราว 92% ของ thread เดียว เพิ่ม lane แล้วไม่เร็วขึ้น
- ถ้าฝั่งเราใช้ CPU เป็นศูนย์ ก็ยังราว 1.8 เท่าที่ 1 connection และ 1.6 เท่าที่ 500 `nw_connection_batch` ไม่ช่วย
- เปิด 500 connection ใน context เดียวใช้ 8-14 วินาที เพราะทุกครั้งที่เปิดใหม่ framework ไล่อัปเดต connection เดิมทั้งหมด แบ่งเป็น 10 privacy context แล้วเหลือราว 1 วินาที (ตารางใช้แบบนี้)

## ข้อเสนอ
ใช้สองทางหลัง interface เดียวกัน
1. **ยิงโหลด:** Secure Transport บน socket และ kqueue ของเรา
2. **request ทั่วไป, h2 และเซิร์ฟเวอร์ที่รับแต่ TLS 1.3:** Network.framework
3. **proxy:** ทำ CONNECT เองบน socket ของเรา จะเห็น 403/407, ใช้กับ localhost ได้ และไม่มีหน้าต่างของระบบ

**จุดอ่อนที่สุด:** Secure Transport เลิกแนะนำตั้งแต่ macOS 10.15 และได้แค่ TLS 1.2 (เซิร์ฟเวอร์ 1.2+1.3 ได้ 1.2, เซิร์ฟเวอร์ 1.3 ล้วนได้ `-9836`) ผลยิงโหลดจึงไม่แทน client ที่ใช้ TLS 1.3 ถ้าต้องยิงโหลดด้วย TLS 1.3 ต้องรับ CPU ของ Network.framework หรือหา TLS ตัวอื่น

**ยังไม่ได้พิสูจน์**
- ความเร็ว TLS 1.3
- Secure Transport กับ client certificate, ALPN, proxy และการไม่ส่งซ้ำ
- Network.framework ผ่าน proxy ที่เราทำ CONNECT เอง
- adapter ยังไม่รองรับ scope cancellation และรายงานทุกการปฏิเสธเป็น `.Handshake`

## รันซ้ำกับเซิร์ฟเวอร์ TLS 1.3
```
build/tls_a load host=127.0.0.1 port=PORT ca=CA.der path=/1k.txt conns=50 seconds=5
build/tls_a load host=127.0.0.1 port=PORT ca=CA.der path=/1k.txt conns=500 lanes=10 pace=16 seconds=5
```
- `ca` เป็น DER หนึ่งใบ, certificate ต้องมี SAN `127.0.0.1` (หรือใส่ `sni=ชื่อ`) และคำตอบต้องมี `Content-Length`
- ถ้าเซิร์ฟเวอร์รับแต่ TLS 1.3 คำสั่ง `secure` จะต่อไม่ได้
- ให้ oha ใช้ `127.0.0.1` เพราะ `localhost` ไป `::1` ก่อน รอบแรกของผมเสียเพราะเรื่องนี้

## FFI
Frameworks: Network, Security, CoreFoundation, Foundation (จาก `objc`) และ libSystem, libobjc

**Network.framework**
- Network: `nw_release nw_endpoint_create_host nw_parameters_create_secure_tcp nw_parameters_create nw_parameters_copy_default_protocol_stack nw_protocol_stack_set_transport_protocol nw_protocol_stack_prepend_application_protocol nw_tcp_create_options nw_tcp_options_set_no_delay nw_tls_create_options nw_tls_copy_sec_protocol_options nw_privacy_context_create nw_privacy_context_disable_logging nw_privacy_context_add_proxy nw_parameters_set_privacy_context nw_proxy_config_create_http_connect nw_proxy_config_add_match_domain nw_proxy_config_set_username_and_password nw_connection_create nw_connection_set_queue nw_connection_set_state_changed_handler nw_connection_start nw_connection_receive nw_connection_send nw_connection_cancel nw_connection_batch nw_connection_copy_protocol_metadata nw_protocol_copy_tls_definition nw_tls_copy_sec_protocol_metadata nw_error_get_error_domain nw_error_get_error_code _nw_content_context_default_message`
- Security: `sec_protocol_options_set_min_tls_protocol_version sec_protocol_options_set_max_tls_protocol_version sec_protocol_options_set_tls_server_name sec_protocol_options_add_tls_application_protocol sec_protocol_options_set_local_identity sec_protocol_options_set_verify_block sec_protocol_metadata_get_negotiated_tls_protocol_version sec_protocol_metadata_get_negotiated_tls_ciphersuite sec_protocol_metadata_get_negotiated_protocol sec_trust_copy_ref sec_identity_create sec_release SecTrustSetAnchorCertificates SecTrustSetAnchorCertificatesOnly SecTrustEvaluateWithError SecCertificateCreateWithData SecPKCS12Import kSecImportExportPassphrase kSecImportToMemoryOnly kSecImportItemIdentity`
- CoreFoundation: `CFRelease CFDataCreate CFStringCreateWithCString CFArrayCreate CFArrayGetValueAtIndex CFDictionaryCreate CFDictionaryGetValue CFErrorGetCode kCFTypeArrayCallBacks kCFTypeDictionaryKeyCallBacks kCFTypeDictionaryValueCallBacks kCFBooleanTrue`
- dispatch และ block: `dispatch_queue_create dispatch_retain dispatch_release dispatch_sync_f dispatch_data_create dispatch_data_get_size dispatch_data_copy_region dispatch_data_create_map _Block_copy _Block_release @indirect`
- libSystem: `__atomic_load_8 __atomic_store_8 __atomic_exchange_8 __atomic_fetch_add_8 calloc free kqueue kevent close memcpy`
- `objc`: `objc_autoreleasePoolPush objc_autoreleasePoolPop objc_getClass sel_registerName`

**Secure Transport เพิ่ม:** `SSLCreateContext SSLSetIOFuncs SSLSetConnection SSLSetPeerDomainName SSLSetProtocolVersionMin SSLSetProtocolVersionMax SSLSetSessionOption SSLHandshake SSLCopyPeerTrust SSLGetNegotiatedProtocolVersion SSLGetNegotiatedCipher SSLWrite SSLRead SSLClose socket connect read write setsockopt fcntl memmove`

**ใช้วัดเท่านั้น:** `getrusage getpid proc_pidinfo proc_pid_rusage rand srand malloc_logger`

รุ่น macOS ขั้นต่ำ: `kSecImportToMemoryOnly` ต้อง 15, proxy API ต้อง 14

## บทเรียน Blood
| อาการ | สาเหตุ | วิธีแก้ |
|---|---|---|
| `extern_signature` | `str` ข้าม C ABI ไม่ได้ | `std.ffi.CStr` หรือ `c"..."` |
| ใช้ `objc` แบบ offline ไม่ได้ | ไม่อยู่ใน cache | copy `block.blood` กับ `objc.blood` แบบไม่แก้ เป็น workspace member |
| stack ล้นเมื่อใช้ `@c_fn` เป็น `malloc_logger` | callback แตะ thread-local ซึ่งเรียก `malloc` ครั้งแรกของแต่ละ thread | ห้ามใช้ callback ของ Blood ดัก `malloc` |
| `cannot provide layer ... in a non-entry function` | layer ใส่ได้ที่ `main` หรือ `test` | `provide` ใน `main` แล้วส่งต่อด้วย `needs` |
| `a closure type forwards fails E` | ระบุ error จริงใน type ของ closure ไม่ได้ | หยิบค่าออกจาก mutex ทำงาน แล้วคืน |
| `expected bool, found ()` | `while true` มี type `()` | ใช้ `loop` |
| `blood failure: X` ไม่บอกรายละเอียด | runtime ไม่พิมพ์ field | `catch { error => ... "$error" }` |
| ปลุก thread 2 ครั้งต่อ request | event "ส่งเสร็จ" ปลุกทุกครั้ง | แจ้งเฉพาะที่ส่งพลาด ลด 4 µs ที่ 1 connection |

## ผลตรวจสุดท้ายและสถานะ
```
ok: check
ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0
```
- lint exit 0 มี advice 5 ข้อ: `unmarked_copy` 4 ข้อ (ของจริงควรเป็น `linear struct`) และ `large_copy_struct` 1 ข้อ
- ยังไม่ commit งานอยู่ที่ `/Volumes/SSD1TB/program-files/ME/_worktrees/bruno-blood/bruno-blood-s1-a/spikes/tls_a/`
- แก้ `workspace.blood` (เพิ่ม member `spikes/tls_a/objc` และ grants 3 บรรทัดของ `http`) และมี `package.lock` ใหม่ที่ราก
- `tools/blood.sh` กับ `tools/queue.sh` ที่ขึ้นว่าแก้ เป็นของที่ส่งมาให้ ไม่ต้อง commit
- เซิร์ฟเวอร์ทดสอบที่ผมเปิดหยุดหมดแล้ว
- ผลดิบอยู่ที่ `/private/tmp/claude-501/s/018080665777/scratchpad/tls_a/results/` (`last_a` ถึง `last_d`, `checks_final.txt`, `cancel_v5_20000.txt`)
