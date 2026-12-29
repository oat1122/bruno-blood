# 02 — ระบบส่ง request (HTTP, GraphQL, gRPC, WebSocket)

ต้นแบบ: `/Volumes/SSD1TB/program-files/ME/bruno` commit `820a6da8d` ทุก path ด้านล่างอยู่ใต้ `packages/` เว้นแต่ขึ้นต้นด้วย `e2e/`
ตัวย่อ: **NET** = `bruno-electron/src/ipc/network`, **REQ** = `bruno-requests/src`, **COM** = `bruno-common/src`, **CLI** = `bruno-cli/src`, **IDX** = `NET/index.js`
ข้อมูลของ Blood มาจาก `blood guide` 0.0.26 และซอร์สที่ `/Volumes/SSD1TB/caches/blood-src/v0.0.26` (ไม่ได้ยืนยันว่า tag ตรง 0.0.26 เป๊ะ และ**ยังไม่ได้คอมไพล์อะไร**)

## 1. สรุป

- ชั้น `http.Client` สำเร็จรูปของ Blood ใช้เป็นเครื่องยนต์หลักไม่ได้: ตั้ง `Host` เองไม่ได้, method เป็น enum ปิด (ส่ง `PURGE` ไม่ได้), redirect ต่างจาก Bruno, ไม่มี proxy, ไม่มี brotli ต้องเขียน HTTP/1.1 ฝั่งส่งเองบน `http.Socket`
- ใช้ของ Blood ได้: `http.Socket`, `tls`, `H2Conn`, `WsConn.from_socket`, `grpc`, `std.compress`, `brotli`, HMAC/SHA/MD5
- TLS 1.3 ล้วนทำให้ใช้ไม่ได้ 4 อย่าง: เซิร์ฟเวอร์ TLS 1.2, client certificate, ปิดการตรวจ certificate, เซิร์ฟเวอร์ที่รับแค่ P-384/P-521 ส่วน custom CA ทำได้
- `proto.gen` ของ Blood อ่าน `.proto` ได้แล้ว แต่**รับเฉพาะ proto3** ขณะที่ `hello.proto` ของเซิร์ฟเวอร์ทดสอบ Bruno เป็น proto2
- แอปกับ CLI ของต้นแบบทำงานต่างกันอย่างน้อย 12 จุด (ข้อ 3.9) ควรมีเครื่องยนต์เดียว ยึดพฤติกรรมแอป
- ต้นแบบมีบั๊กจริงในขอบเขตนี้หลายจุด (ข้อ 3.10) ต้องตัดสินว่าจะลอกหรือแก้
- goals.md ยังไม่พูดถึงฟีเจอร์ 20 กว่ารายการ (ทำเครื่องหมาย ★ ในตาราง)

## 2. รายการฟีเจอร์

ขนาด S/M/L/XL · ★ = `docs/goals.md` ยังไม่พูดถึง

### 2.1 ตัวแปรและเตรียม request

| ฟีเจอร์ | พฤติกรรมที่ต้องเหมือนเดิม | ต้นแบบ | ขนาด | ต้องมีก่อน | Blood |
|---|---|---|---|---|---|
| แทนค่า `{{x}}` | เรียกซ้อน, กันวน, dot path, object→JSON, ไม่เจอคงข้อความเดิม | `COM/interpolate/index.ts` | M | — | เขียนเอง |
| ลำดับตัวแปร | ข้อ 3.2 | `NET/interpolate-vars.js:68`, `NET/interpolate-string.js:37` | M | โหลด collection | เขียนเอง |
| ตัวแปรมีชนิด ★ | string/number/boolean/object ค่าผิดคงข้อความเดิม | `COM/utils/datatype.ts` | S | — | `std.json` |
| ตัวแปรสุ่ม `{{$x}}` | 118 ตัว (นับด้วย grep) | `COM/utils/faker-functions.ts` | L | — | ไม่มี faker ต้องทำตารางคำเอง |
| prompt `{{?ชื่อ}}` | ถามก่อนส่ง ห้ามมีช่องว่างหัวท้าย | `COM/utils/prompt-variables.ts` | S | หน้าจอถามค่า | เขียนเอง |
| `process.env.*` + workspace `.env` ★ | collection `.env` > workspace `.env` > env เครื่อง | `bruno-electron/src/store/process-env.js` | S | อ่าน `.env` | `std` env |
| path param `:id`, OData ★ | ว่าง/ปิดอยู่คงข้อความเดิม | `NET/interpolate-vars.js:185` | S | แทนค่า | เขียนเอง |
| encodeUrl ★ | path ไม่ encode ซ้ำ, query encode ซ้ำได้ | `COM/utils/url/index.ts:186` | S | — | เขียนเอง |
| รายงานตัวแปรที่หาไม่เจอ ★ | แสดงใน timeline | `IDX:970` | S | แทนค่า | เขียนเอง |
| รวม header/auth 3 ระดับ | ข้อ 3.3 | `bruno-electron/src/utils/collection.js:26,883` | M | โหลด collection | เขียนเอง |
| body ทุกแบบ | json/text/xml/sparql/file/form/multipart/graphql | `NET/prepare-request.js` | M | ข้างบน | เขียนเอง |
| multipart, `multipart/mixed` | ชนิดและ boundary ที่ตั้งเองคงไว้ | `bruno-electron/src/utils/form-data.js:61`, `IDX:724` | M | body | เขียนเอง |
| ส่งไฟล์ ≥20 MB แบบ stream ★ | ไม่โหลดทั้งไฟล์ | `NET/prepare-request.js:11` | M | ตัวส่ง h1 | `std.fs` + Socket |

### 2.2 การส่งและรับ

| ฟีเจอร์ | พฤติกรรมที่ต้องเหมือนเดิม | ต้นแบบ | ขนาด | ต้องมีก่อน | Blood |
|---|---|---|---|---|---|
| HTTP/1.1 | header คงลำดับและตัวพิมพ์, `Host` เองได้, method อะไรก็ได้ | `NET/axios-instance.js:155` | L | tls | `http.Socket`; `http.Client` ใช้ไม่ได้ |
| header อัตโนมัติ + omitHeaders ★ | 5 ตัว, `Host` ตัดไม่ได้ | `COM/headers/default-headers.ts` | S | h1 | เขียนเอง |
| localhost ลอง IPv6 ก่อน ★ | ลอง `::1` แล้วค่อย IPv4 | `NET/axios-instance.js:194` | S | h1 | dial เอง |
| เลือกรุ่น HTTP ★ | auto / 1.1 / 2 / inherit ค่าเริ่ม 1.1 | `COM/http-version.ts`, `REQ/utils/http2/resolve-http-version.ts` | S | — | — |
| HTTP/2 | ALPN, fallback, ลองใหม่ | `REQ/utils/http2/` | L | tls, h1 | `H2Conn` บน Socket ของเรา; `H2Socket.connect` ได้แค่ IPv4 |
| redirect | ข้อ 3.6 | `NET/axios-instance.js` | M | h1, cookie | layer ของ Blood ต่างกฎ เขียนเอง |
| forwardAuthorizationHeader ★ | ไม่มีค่า = ส่งต่อ, request ใหม่ = ไม่ส่ง | `IDX:154`, `COM/constants.ts:1` | S | redirect | เขียนเอง |
| timeout, ยกเลิก | 0 = ไม่จำกัด | `IDX:359`, `bruno-electron/src/utils/cancel-token.js` | M | h1 | `race`; DNS/connect ของ `http` ขัดกลางทางไม่ได้ |
| SSE ★ | ข้อ 3.7 | `bruno-electron/src/utils/sse-event-parser.js` | M | h1 | เขียน parser เองให้ตรง |
| คลายบีบอัด | gzip, compress, deflate, br | adapter ของ axios 1.21.0 | M | h1 | `std.compress`, `brotli`; LZW (`compress`) ไม่มี |
| ถอด charset ★ | จาก content-type, BOM, ไม่รู้จัก→utf-8 | `bruno-electron/src/utils/common.js:90` | M | — | ไม่มีตาราง charset ต้องเขียน |
| response ใหญ่ ★ | แสดงผลจำกัด 10 MB ตั้งได้ถึง 500 | `COM/constants.ts:6` | S | — | เพดาน 8 MiB มีเฉพาะ client สำเร็จรูป |
| Content-Length คู่ Transfer-Encoding ★ | ยอมรับ อ่านแบบ chunked | `REQ/network/content-length-with-transfer-encoding.js` | S | h1 | เขียนใน h1 เอง |
| timeline ★ | header จริงที่ส่ง, redirect, tls, proxy, ปิดรหัส proxy ด้วย `*` | `NET/axios-instance.js`, `REQ/network/sent-headers.ts` | M | h1 | เขียนเอง |
| เวลาตอบ ★ | รวมทุก hop ใช้นาฬิกา monotonic ไม่รวมช่วงระหว่าง hop | `REQ/network/response-time.ts` | S | h1 | `std.time` |
| บันทึก response ลงไฟล์ ★ | ชื่อจาก content-disposition → URL → `response.<ext>` | `IDX:2391` | S | — | dialog จาก `ui` |
| onFail ★ | สคริปต์รับ error เมื่อไม่มี response | `IDX:1186` | S | สคริปต์ | งานฝั่ง Lua |

### 2.3 TLS, proxy, cookie

| ฟีเจอร์ | พฤติกรรมที่ต้องเหมือนเดิม | ต้นแบบ | ขนาด | ต้องมีก่อน | Blood |
|---|---|---|---|---|---|
| ตรวจ certificate + custom CA ★ | CA เครื่อง + ไฟล์เพิ่ม, เลือกตัด CA เดิมได้ | `NET/cert-utils.js`, `REQ/utils/ca-cert.ts` | M | — | `tls.TrustStore.system/from_pem` |
| ปิดการตรวจ certificate | — | `bruno-electron/src/store/preferences.js:16` | — | — | ทำไม่ได้ |
| client certificate | cert+key หรือ pfx ตามโดเมน | `NET/cert-utils.js` | — | — | ทำไม่ได้ |
| SSL session cache ★ | ตัวเลือก ปิดเป็นค่าเริ่ม | `preferences.js:16` | — | — | ไม่มี resumption ตัดออกได้ |
| HTTP proxy, HTTPS proxy | CONNECT, auth, bypass | `bruno-electron/src/utils/proxy-util.js` | M | tls, h1 | เขียนเองบน Socket |
| SOCKS4/5 | auth | เดียวกัน | M | Socket | เขียนเอง |
| proxy ของเครื่อง ★ | env ก่อน แล้ว `scutil --proxy` / linux / windows | `REQ/network/system-proxy/` | M | proxy | เรียกคำสั่งระบบ |
| PAC | — | `REQ/utils/pac-resolver.ts` | — | — | ทำไม่ได้ (JavaScript) |
| cookie jar | ข้อ 3.8 | `REQ/cookies/index.ts` | M | — | jar ของ Blood เข้มกว่า ควรเขียนเอง |
| เก็บ cookie ลงเครื่อง | เข้ารหัส, หน่วง 5 วินาที | `bruno-electron/src/store/cookies.js` | S | jar, ที่เก็บลับ | Keychain + AES-GCM |

### 2.4 Auth

| แบบ | จุดสำคัญ | ต้นแบบ | ขนาด | Blood |
|---|---|---|---|---|
| none / inherit | folder `none` หยุดการสืบทอด | `utils/collection.js:883` | S | — |
| basic, bearer | basic สร้างหลังแทนค่า | `NET/interpolate-vars.js` | S | base64 |
| API key | header หรือ query; query เติม**หลัง** cookie และลายเซ็น | `IDX:395` | S | — |
| WSSE | ข้อ 3.10 ข้อ 1 | `NET/prepare-request.js:334` | S | SHA-1 |
| digest | MD5, qop auth, ลองครั้งเดียวเมื่อ 401 | `REQ/auth/digestauth-helper.js` | S | `std.crypto` md5 |
| NTLM | ทั้ง 3 จังหวะต้องอยู่ socket เดียว, HTTP/1.1 | `IDX:200`, `REQ/auth/ntlm.ts` | L | ไม่มี MD4 และไม่พบ HMAC-MD5 เขียนบน md5 ที่มี; เซิร์ฟเวอร์ทดสอบตรวจแบบ NTLMv2 (`bruno-tests/src/ntlm/messages.js:98`) |
| AWS v4 | profile จาก `~/.aws` ★, ไม่มี key → ส่งแบบไม่เซ็น | `NET/awsv4auth-helper.js` | M | HMAC-SHA256 |
| OAuth1 | HMAC/RSA SHA1/256/512, PLAINTEXT, 3 ตำแหน่ง, body hash | `REQ/auth/oauth1-request-authorization.ts` | L | เซ็น RSA PKCS#1 v1.5 ไม่มี แต่ `rsa_modpow` เปิดใช้ได้ |
| Akamai EdgeGrid | hash body เฉพาะ POST ไม่เกิน 131072 | `REQ/auth/edgegrid-helper.js`, `COM/utils/edgegrid.ts` | S | HMAC-SHA256 |
| OAuth2 4 grant | ข้อ 3.5 | `bruno-electron/src/utils/oauth2.js` | XL | localhost listener + เปิดเบราว์เซอร์ |

### 2.5 GraphQL, gRPC, WebSocket

| ฟีเจอร์ | พฤติกรรมที่ต้องเหมือนเดิม | ต้นแบบ | ขนาด | ต้องมีก่อน | Blood |
|---|---|---|---|---|---|
| ส่ง GraphQL | body `{query, variables}` variables เสีย → error ก่อนส่ง | `IDX:701` | S | ตัวส่ง | — |
| introspection | ใช้ header ของ collection+request **ไม่รวม folder** | `NET/prepare-gql-introspection-request.js:7` | S | ตัวส่ง | — |
| gRPC 4 แบบ | unary, client, server, bidi | `REQ/grpc/grpc-client.js` | L | tls, codec | `grpc` `open_call/send/recv` |
| โหลด `.proto` | importPaths, เก็บชื่อ field เดิม | เดียวกัน, `NET/grpc-event-handlers.js:490` | L | — | `proto.gen` เฉพาะ proto3 |
| codec JSON↔protobuf ตอนรัน | int64/enum/bytes เป็นข้อความ, เติมค่า default | เดียวกัน | L | โหลด proto | เขียนเองบน `proto` |
| reflection | v1 แล้วลอง v1alpha | `NET/grpc-event-handlers.js:406` | M | codec | เขียนเอง |
| URL มี subpath ★ | ตัวพิมพ์ต้องคงเดิม | `e2e/tests/grpc/subpath` | S | gRPC | host config ไม่รับ subpath ต้องตรวจทาง `open_call` |
| unix socket / named pipe ★ | `unix:` | `REQ/grpc/grpc-client.js` | M | gRPC | `grpc` ไม่รองรับ |
| metadata `-bin` ★ | ถอด base64 | `NET/prepare-grpc-request.js:11` | S | gRPC | — |
| ข้อความตัวอย่าง ★ | สร้างจาก schema | `REQ/grpc/grpcMessageGenerator.js` | S | codec, ตัวแปรสุ่ม | — |
| สร้างคำสั่ง grpcurl ★ | — | `REQ/grpc/grpc-client.js:1034` | S | — | — |
| WebSocket | subprotocol, ping, หลายข้อความ, redirect | `REQ/ws/ws-client.js`, `NET/ws-event-handlers.js` | L | tls | `WsConn.from_socket`; ตั้ง `Sec-WebSocket-Version` ไม่ได้ |

## 3. รายละเอียดที่พลาดง่าย

### 3.1 ลำดับจริงตั้งแต่กดส่งจนได้ผล (คำตอบข้อ 1)

1. `send-http-request` (`IDX:1509`) รวม env กับ process env แล้วเรียก `runRequest` (`IDX:816`) → แจ้ง `request-queued` (953)
2. `prepareRequest` (964): รวม header/ตัวแปร/สคริปต์/auth ตามระดับ, ใส่ content-type, สร้าง body, อ่านไฟล์
3. เก็บ cancel token (1005)
4. **สคริปต์ pre-request** (645) เห็น request ที่**ยังไม่แทนตัวแปร** แก้ตัวแปร, request และ cookie ได้ ถ้าพังหยุดตรงนี้ ไม่ส่ง (1069)
5. **แทนตัวแปร** (685) → เติม `http://` ถ้าไม่มี scheme (687) → `encodeUrl` (695) → แปลง GraphQL variables (701) → form-urlencoded (715) → multipart (724)
6. `configureRequest` (125): certificate + **proxy** → redirect → รุ่น HTTP → NTLM (200) → OAuth1 (206) → **OAuth2 ขอ token** (214) → AWS (344) → digest (350) → EdgeGrid (354) → timeout (359) → **cookie จาก jar** (364) → API key แบบ query (395)
7. แจ้ง `request-sent` (1108) ส่ง token และตัวแปร `$oauth2.*` กลับหน้าจอ (1117)
8. ส่ง (1153) interceptor ทำงานย้อนลำดับที่ลงทะเบียน การเซ็น AWS/EdgeGrid จึงเกิดก่อน interceptor หลัก (`NET/axios-instance.js:155`) ที่หา localhost, ตัด header และตั้ง proxy
9. รับ: ไม่ใช่ SSE → เก็บครบก่อน (1157); status ไม่ใช่ 2xx ถือเป็นผลปกติ (1177); ไม่มี response → onFail แล้วคืน error ในผล (1186)
10. ถอด charset และ JSON → เก็บ cookie (1218) → บันทึก jar
11. ตัวแปร post-response → **สคริปต์ post-response** → assertion → **tests** (1228) SSE ทำขั้นนี้ตอน stream ปิด (1370)
12. คืนผล (1405): status, headers, data, dataBuffer (base64), size, duration, timeline, requestSent, httpVersion **error อยู่ในผล ไม่ throw** (1448)

Runner (1598–2388): ข้าม gRPC และ request ที่มี prompt, `nextRequestName` กระโดดได้ 10000 ครั้ง `null` หยุด, `requestSent` บันทึกก่อนใส่ auth/cookie จึงไม่เห็นสองอย่างนี้, ไม่บันทึก cookie jar ลงดิสก์

### 3.2 ลำดับตัวแปร (คำตอบข้อ 2)

ต่ำ → สูง: global environment < collection < environment < folder (นอก→ใน) < request < `$oauth2.<id>.<key>` < runtime < prompt

- `$oauth2.*` มีเฉพาะทาง `interpolateVars` ไม่มีใน `interpolate-string.js`
- `{{process.env.X}}` แยกคนละ namespace ไม่ชนกับตัวอื่น
- ใน environment: ตัวที่สืบทอดก่อน ตัวเองทับ, ค่าธรรมดาก่อน **secret ทับทีหลัง**, เติม `__name__` (`utils/collection.js:825`) ใช้เฉพาะตัวที่เปิดอยู่
- `{{$name}}` ทำก่อนทุกอย่าง และสุ่มใหม่ทุกครั้งที่เรียก interpolate แต่ละช่องของ request จึงได้ค่าไม่ซ้ำกัน
- ไม่ตัดช่องว่างใน `{{ x }}` และ key ที่มีจุดตรงตัวชนะ dot path
- JSON body: ค่าที่แทนต้อง escape `\ \n \r \t "`; form และ multipart แทนเฉพาะ value; body แบบไฟล์ไม่แทน

### 3.3 เตรียม request

- header ซ้ำชื่อ: ระดับในชนะ เทียบชื่อ**ตรงตัวพิมพ์** ยกเว้น `content-type` (`utils/collection.js:26`)
- content-type เริ่มต้น: json, `text/plain`, `application/xml`, `application/sparql-query`, `application/octet-stream` (ไฟล์; ค่าในรายการไฟล์ทับ), form, multipart, graphql→json; ไม่มี body → ไม่ใส่
- JSON ตัด comment ออกก่อนส่ง
- multipart: ชื่อไฟล์ใช้ basename, path สัมพัทธ์นับจาก collection
- ค่าเริ่มของ request ใหม่ใน `COM/constants.ts` คือ `encodeUrl: true` แต่ request ที่สร้างจากคำสั่ง cURL ใช้ `encodeUrl: false` (`bruno-app/src/components/Sidebar/NewRequest/index.js:213`)

### 3.4 header ที่ส่งเอง

`User-Agent: bruno-runtime/<version>`, `Accept: application/json, text/plain, */*`, `Accept-Encoding: gzip, compress, deflate, br`, `Connection: keep-alive`, `Host`
ผู้ใช้ตั้งเองชนะ สคริปต์ลบแล้วต้องไม่กลับมา ถ้าไม่ถอด LZW ให้ตัดสินว่าจะตัด `compress` ออกจาก `Accept-Encoding` (ข้อเสนอ: ตัดออกและจดไว้ใน parity)

### 3.5 OAuth2 และที่เก็บ token (คำตอบข้อ 3)

| Grant | แอป | CLI | จุดที่ต้องเหมือน |
|---|---|---|---|
| authorization_code | ✅ | ❌ | PKCE S256 เลือกได้, ตรวจ state แบบไม่ตรงคือล้ม |
| client_credentials | ✅ | ✅ | ส่ง id/secret เป็น basic header หรือ body |
| password | ✅ | ✅ | เหมือนข้างบน |
| implicit | ✅ | ❌ | HTTP เท่านั้น gRPC/WS ไม่มี |

- ตั้งค่าร่วม: scope, state (ว่าง = สุ่ม 16 byte hex), พารามิเตอร์เพิ่มแยก authorization/token/refresh ส่งทาง header/query/body, เลือกใช้ `access_token` หรือ `id_token` ★, วางใน header (มี prefix) หรือ query, autoFetch, autoRefresh, refreshTokenUrl
- token ที่ไม่มีวันหมดอายุถือว่าใช้ได้ตลอด การขอ token ใช้ HTTP/1.1 เสมอ
- ที่เก็บ: `oauth2.json` ค่าเข้ารหัส ค้นด้วย collectionUid + accessTokenUrl (implicit ใช้ authorizationUrl) + credentialsId (`bruno-electron/src/store/oauth2.js`) CLI เก็บในหน่วยความจำ
- เข้ารหัส: `$00:` = Electron safeStorage, `$01:` = AES-256-CBC (`utils/encryption.js`) แอปใหม่อ่าน `$00:` ตรง ๆ ไม่ได้ ข้อเสนอของใหม่: กุญแจใน Keychain + AES-GCM
- callback เริ่มต้น `https://oauth.usebruno.com/callback` (`utils/oauth2.js:11`) ใช้หน้าต่างฝังดักหรือ deep link ซึ่ง Blood ไม่มี webview และไม่พบการจดทะเบียน URL scheme → ต้องเป็น `http://localhost:<port>/…`
- รอเบราว์เซอร์ 5 นาที ครั้งละ 1 รายการ (`NET/authorize-user-in-system-browser.js`)

### 3.6 Redirect, timeout, ยกเลิก (คำตอบข้อ 4)

- ตาม 301/302/303/307/308 สูงสุด 5 (`COM/utils/index.ts:119`) ครบแล้วคืน response 3xx ไม่ใช่ error
- 301/302/303 → GET **ทุก method** ยกเว้น HEAD และตัด body; 307/308 คงเดิม multipart สร้างใหม่
- ข้าม origin: ตัด `x-amz-*` และไม่เซ็นใหม่, รหัสที่อยู่ใน URL ตัดเสมอ, `Authorization` ตัดเมื่อ forwardAuthorizationHeader ปิด
- cookie เก็บทุก hop ตอน redirect ค่าจาก jar **แทน** header `cookie` ทั้งก้อน แต่ครั้งแรกเป็นการรวม โดย jar ชนะชื่อที่ซ้ำ
- timeout: ค่าของ request หรือ inherit → preference (0 = ไม่จำกัด)
- ยกเลิก: ผลเป็น `statusText: 'REQUEST_CANCELLED'` มี timeline ใน Blood ต้องยกเลิกได้ระหว่าง DNS และ connect ด้วย จึงควร dial เอง

### 3.7 SSE, ขนาด, การถอดรหัส (คำตอบข้อ 4 ต่อ)

- เป็น SSE เมื่อ content-type มี `text/event-stream` (`IDX:88`) ส่งข้อมูลให้หน้าจอทีละส่วน จบแล้วค่อยรัน tests
- parser รับ `\r\n`, `\n`, `\r` และ BOM ใช้แค่ `data`/`event`, เหตุการณ์สุดท้ายที่ไม่มีบรรทัดว่างปิดก็ส่งออก (ต่างจากมาตรฐาน จึงอย่าใช้ parser ของ Blood โดยไม่เทียบ)
- ผู้ใช้กดหยุด → ไม่มีเหตุการณ์ end
- response ปกติเก็บทั้งก้อนในหน่วยความจำ ต้องทดสอบที่ 64 MB
- charset ต้องมีอย่างน้อย utf-8, utf-16le/be, iso-8859-1 (มี fixture) แล้วเพิ่ม windows-1252, iso-8859-*, tis-620/windows-874, shift_jis, euc-*, gb18030, big5 ตามลำดับ
- axios 1.21.0 ถอด zstd หรือไม่: **ยังไม่ได้ตรวจ** (ไม่มี `node_modules/axios` ในเครื่อง)

### 3.8 Cookie

ใช้ tough-cookie แบบหลวม, cookie `Secure` ส่งไป localhost ได้, ตัวหมดอายุไม่คืน, รองรับ `__Host-`, เปิดปิดการเก็บ/ส่งแยกกัน jar ของ Blood ไม่ยอมส่ง `Secure` บน http และจำกัด 4096 B / 50 / 3000

### 3.9 แอปต่างจาก CLI ตรงไหน

| เรื่อง | แอป | CLI (`CLI/runner/`) |
|---|---|---|
| prompt | ถาม | ข้าม request |
| API key แบบ query | เติมท้ายสุดหลังแทนค่า | เติมใน prepare ก่อนแทนค่า URL ที่มี `{{}}` จึงไม่ได้ key |
| query ใน URL | คงข้อความเดิม | ใช้ `url.search` ที่ถูก normalize |
| scheme/encodeUrl | ก่อนแปลง GraphQL | หลังแปลง GraphQL |
| form/multipart | ก่อน cookie | หลัง cookie |
| ลำดับ auth | OAuth1 → OAuth2 → AWS | OAuth2 → OAuth1/AWS |
| แทนค่าใน cert/proxy/AWS | ทุกระดับ | ขาด collection/folder/request (`run-single-request.js:418`) |
| proxy inherit | ค่าของแอป | proxy ของเครื่องทันที |
| OAuth2 | 4 grant + refresh | 2 grant ไม่มี refresh ขอไม่ได้ก็ยังส่ง |
| อ่าน cert ไม่ได้ | error | แค่ log |
| SSE, gRPC, WebSocket | มี | ไม่มี |
| cookie/token | เก็บลงดิสก์ | หน่วยความจำ, `--disable-cookies` |
| สคริปต์ pre-request พัง | ผลมี error ไม่ส่ง | status `error` |

### 3.10 จุดที่ต้นแบบดูเป็นบั๊ก (อ่านจากโค้ด ไม่ได้รันยืนยัน)

1. WSSE คำนวณก่อนแทนตัวแปร รหัสที่เป็น `{{password}}` จึง hash ข้อความดิบ (`NET/prepare-request.js:334`, CLI เหมือนกัน)
2. refreshTokenUrl ต่างจาก accessTokenUrl → หา token ไม่เจอ → ส่งแบบไม่มี token (`utils/oauth2.js:645`)
3. คำตอบ refresh ที่ไม่มี `refresh_token` ทำให้ตัวเก่าหาย
4. cookie ของ hop สุดท้ายเก็บใต้ URL แรก (`IDX:1218`)
5. WebSocket + OAuth2 แบบ query: token เขียนผิด object จึงไม่ถูกส่ง
6. WebSocket ไม่ผ่าน proxy เลย และจับคู่ certificate ด้วย URL ที่ยังไม่แทนค่า
7. gRPC ไม่ใช้ API key แบบ query และใช้ได้แค่ HTTP CONNECT proxy
8. OAuth2/AWS ตั้งค่าไม่ครบ → ส่งแบบไม่มี auth โดยไม่เตือนบนหน้าหลัก

### 3.11 gRPC และ WebSocket

- gRPC ไม่มี scheme: loopback → `grpc://` อื่น ๆ → `grpcs://`; ข้อความต้องเป็น JSON; unary/server stream ส่งข้อความแรกตอนเริ่ม; end = ปิดฝั่งส่ง; ไม่พบการตั้ง deadline → ใน Blood ใช้ `without_default_timeout` (ค่าเริ่ม 30 วินาที)
- hook 4 ตัวของ gRPC เรียงคิว ไม่ให้ข้อความแซงกัน (`NET/grpc-script-orchestration.js`)
- WebSocket ไม่มี scheme: มี `localhost`/`127.0.0.1` → `ws://` อื่น ๆ → `wss://`; handshake 30000 ms; ข้อความที่ส่งก่อนเปิดเข้าคิว; ปิดแล้วรอ 5 วินาทีจึงตัด (1006); แทนค่าแบบ escape เฉพาะข้อความที่เป็น JSON

### 3.12 สิ่งที่ทำไม่ได้ด้วย TLS 1.3 ล้วน (คำตอบข้อ 5)

| ทำไม่ได้ | ผู้ใช้เจออะไร | ทางออกในแอป |
|---|---|---|
| เซิร์ฟเวอร์ TLS 1.2 เท่านั้น | API เก่าและระบบองค์กรบางแห่งต่อไม่ได้เลย สัดส่วนจริงไม่ได้วัด | error บอกสาเหตุ ดู `tls.Rule.VersionDowngrade` และ alert 70 |
| client certificate (mTLS) | API ธนาคาร/องค์กรที่บังคับ cert ใช้ไม่ได้ รวม gRPC/WSS | ตั้งค่ายังอ่านและเก็บไว้ แต่ส่งแล้วเตือน |
| ปิดการตรวจ certificate | self-signed ต้องเพิ่ม CA เอง | ปุ่มเพิ่ม custom CA จากหน้าจอ error |
| certificate ที่ไม่มี SAN (มีแค่ CN) | ระบบภายในรุ่นเก่าต่อไม่ได้ | error บอกว่าขาด SAN |
| เซิร์ฟเวอร์รับแค่ P-384/P-521 | handshake ล้ม | error บอกว่าไม่มีกลุ่มร่วม |
| session resumption | ช้ากว่าเดิมเมื่อเปิด connection ใหม่ | ใช้ keep-alive |

`http` ยุบ `VersionDowngrade` กับอีกหลายสาเหตุเป็น `TlsErrorKind.Handshake` เดียว (`pkg/http/tls/native_tls.blood`) ถ้าใช้ error ของ `http` จะบอกสาเหตุไม่ได้ ต้องเรียก `tls` เอง และเป็น pre-alpha ที่ยังไม่ผ่านการตรวจความปลอดภัย
มีโฟลเดอร์ `pkg/tls/openssl` ในซอร์ส **ยังไม่ได้เปิดอ่าน** และขัดกับข้อตัดสิน "Blood ล้วน" จึงไม่เสนอ

## 4. วิธีตรวจว่าเหมือนต้นแบบ (คำตอบข้อ 6)

**เซิร์ฟเวอร์ `bruno-tests/src`** HTTP+WS+GraphQL พอร์ต 8081 (`PORT`), gRPC 50051 (`GRPC_PORT`) ต้องใช้ Node และ `npm install` → รันบน Colab ตามกฎผู้ใช้

| ตรวจได้ | route |
|---|---|
| header, method, query, body ที่ถึงเซิร์ฟเวอร์จริง | `/api/echo/{headers,anything/*,path/*,json,text,xml-raw,bin,custom}` |
| charset, BOM | `/api/echo/{iso-enc,bom-json-test,custom}` |
| multipart และไฟล์ | `/api/multipart/mixed-content-types`, `/api/file-binary/*` |
| redirect | `/api/redirect/{:count,cross-origin,multipart-redirect-source}` |
| SSE | `/api/sse/{stream,finite,mixed-formats,named-events,connections}` ตัวหลังใช้พิสูจน์ว่ายกเลิกแล้ว connection ปิดจริง |
| ขนาด, เวลา, framing | `/api/large-payload?size=` (ถึง 64 MB), `/api/wait-for`, `/api/content-length-with-transfer-encoding/*` |
| auth | basic, bearer, wsse, cookie, edgegrid, oauth1, oauth2 (password, authorization_code, client_credentials) |
| GraphQL, WS (echo, headers, query, subprotocol `soap`) | `/ws`, `/ws/sub-proto` |
| gRPC 4 แบบ + reflection + subpath 2 ตัวพิมพ์ | `hello.HelloService` (**proto2**) |
| NTLM | `src/ntlm` เปิดแยกผ่าน `startNtlmServer` ตรวจว่าใช้ socket เดียว |

ไม่พบในเซิร์ฟเวอร์หลัก: HTTPS, HTTP/2, digest, AWS v4, proxy, implicit → ใช้ตัวอื่น

- `e2e/tests/http2/server` (8443 dual, 8446 mTLS, 8447 limited, 3129 proxy ใส่รหัส) มี digest, OAuth2, `PURGE`, flow control และ collection ครบชุด
- `e2e/tests/ssl/custom-ca-certs/server` และ `ssl/client-certs/server` (9443, 9444)
- `e2e/tests/proxy/pac/server` (proxy 18888, เป้า 19000)
- keycloak ใน `bruno-tests/keycloak-*` (5 ไฟล์ต่อชุด) ต้องมี docker
- AWS v4 ใช้ test vector ของ AWS ที่ต้องหาเพิ่ม ในต้นแบบไม่พบ

**collection ที่รันเทียบได้** `bruno-tests/collection` 246 ไฟล์ `.bru` (scripting 161, response-parsing 19, echo 15, auth 13 ในขอบเขตนี้มีประมาณ 80) `collection_oauth2` 11, `yml-collection` 10 สคริปต์เป็น JS ต้องแปลงเป็น Lua ก่อนจึงรันได้ทั้งไฟล์ ช่วงแรกใช้เฉพาะ request กับ assert

**unit spec ที่ควรแปลงเป็นตารางทดสอบ**
- `COM/interpolate`, `COM/utils/url`, `COM/headers`, `COM/http-version`
- `bruno-electron/tests/network/{prepare-request,interpolate-vars,axios-instance,request-url-flow,prepare-grpc-request,prepare-ws-request}.spec.js`
- `bruno-electron/src/utils/sse-event-parser.spec.js`, `REQ/auth/*.spec.*`, `REQ/cookies/*`, `REQ/grpc/grpc-client.spec.js`, `REQ/ws/*.spec*`, `REQ/utils/http2/tests` (11 ไฟล์), `REQ/network/system-proxy` (5 ไฟล์)

**วิธีเทียบที่แนะนำ**: เก็บ byte ที่ต้นแบบส่งจริงจาก `/api/echo/anything` เป็น golden แล้วให้ตัวใหม่ส่ง request เดียวกัน เทียบ header, body, จำนวน hop ใช้ข้อมูลทดสอบเท่านั้น

## 5. ชิ้นงานที่เสนอ

ทุกชิ้นวางเทสต์ข้างไฟล์ (`*_tests.blood`) และถือเฉพาะโฟลเดอร์ตัวเอง "เซิร์ฟเวอร์" = ของข้อ 4 บน Colab

| # | ชื่อ / โฟลเดอร์ | ทำอะไร | ต้องรอ | ยาก | เสร็จเมื่อ |
|---|---|---|---|---|---|
| E0 | ลองของจริง `spikes/wire/` (ลบเมื่อจบ) | พิสูจน์บน 0.0.26: dial+ยกเลิก, TLS บน Socket ที่ผ่าน CONNECT, `H2Conn` บน Socket เดียวกัน, `WsConn.from_socket`, gRPC subpath | — | ยาก: ทุกชิ้นพึ่งผลนี้ | มีโปรแกรม 5 ตัวรันผ่านกับเซิร์ฟเวอร์จริง และจดข้อจำกัด |
| E1 | ตัวแปร `vars/` | แทนค่า, ลำดับ, ชนิด, prompt, path param, encodeUrl | รูปข้อมูล collection | กลาง | กรณีใน spec ของ interpolate, url, datatype ผ่านครบ |
| E2 | ตัวแปรสุ่ม `fake/` | 118 ตัว | — | ง่าย แต่เยอะ | ทุกชื่อในต้นแบบมีค่าออก และรูปแบบผ่าน regex ต่อชื่อ |
| E3 | เตรียม request `request/` | รวมระดับ, body, content-type, multipart | E1 | กลาง | กรณีใน `prepare-request.spec.js` ที่ไม่ใช่สคริปต์ผ่าน |
| E4 | TLS `net/tls/` | CA เครื่อง+เพิ่ม, แปล error เป็นข้อความ | E0 | ยาก: ความปลอดภัย | custom CA ผ่าน, CA ผิดถูกปฏิเสธ, เซิร์ฟเวอร์ TLS 1.2 ได้ข้อความเฉพาะ |
| E5 | HTTP/1.1 `net/h1/` | เขียน/อ่าน, IPv6, keep-alive, timeout, ยกเลิก, stream ไฟล์, timeline | E0, E4 | ยาก | echo, framing, large 64 MB, wait-for ผ่าน; ยกเลิกแล้ว `/api/sse/connections` เป็น 0 |
| E6 | ถอดรหัส `net/decode/` | gzip, deflate, br, charset, SSE | — | กลาง | fixture response-parsing และ spec ของ SSE ผ่าน |
| E7 | cookie `cookies/` | jar และบันทึกแบบเข้ารหัส | — | กลาง | กรณีใน spec cookies ผ่าน, เปิดแอปใหม่ cookie ยังอยู่ |
| E8 | redirect `net/redirect/` | กฎข้อ 3.6 | E5, E7 | กลาง | `/api/redirect/*` ทุกตัว ตรงกับ golden |
| E9 | auth พื้นฐาน `auth/basic/` | basic, bearer, API key, WSSE, digest, EdgeGrid | E3 | กลาง | route auth ผ่าน, digest ผ่านกับเซิร์ฟเวอร์ http2 |
| E10 | auth แบบเซ็น `auth/sign/` | AWS v4 + profile, OAuth1 รวม RSA | E3 | ยาก: RSA เอง | spec OAuth1 ผ่าน, test vector AWS ตรงทุก byte |
| E11 | NTLM `auth/ntlm/` | MD4, HMAC-MD5, NTLMv2, 3 จังหวะ | E5 | ยาก | `startNtlmServer` ตอบว่ารู้รหัสบน socket เดียว |
| E12 | OAuth2 `auth/oauth2/` | 4 grant, PKCE, refresh, เก็บ token, listener | E5, ที่เก็บลับ | ยาก | 3 grant กับเซิร์ฟเวอร์, state ผิดถูกปฏิเสธ, refresh ไม่ทำ token เดิมหาย |
| E13 | proxy `net/proxy/` | CONNECT, SOCKS4/5, bypass, proxy เครื่อง | E4, E5 | กลาง | ผ่าน proxy 18888 และ 3129, รหัสผิดได้ 407 ที่อ่านรู้เรื่อง |
| E14 | HTTP/2 `net/h2/` | auto/บังคับ/fallback/ลองใหม่ | E4, E5 | ยาก | collection ใน `e2e/tests/http2` ที่ไม่ใช้ mTLS ผ่าน |
| E15 | ประกอบการส่ง `send/` | ลำดับข้อ 3.1, จุดเสียบสคริปต์, ผลลัพธ์, สถานะ | E1–E9 | ยาก: รวมทุกส่วน | `verify` ผ่านว่าไม่มีสถานะค้าง, ลำดับขั้นมีเทสต์ด้วย stub |
| E16 | GraphQL `graphql/send/` | ส่ง, introspection | E15 | ง่าย | schema จากเซิร์ฟเวอร์โหลดได้, variables เสียได้ error ก่อนส่ง |
| E17 | proto `grpc/schema/` | โหลด import, proto2+proto3, codec JSON, descriptor | — | ยาก: Blood รับแค่ proto3 | `hello.proto` อ่านได้, encode แล้ว decode ได้ค่าเดิมทุกชนิด |
| E18 | gRPC `grpc/call/` | 4 แบบ, reflection, metadata, hook, grpcurl | E4, E17 | ยาก | 4 method กับเซิร์ฟเวอร์ผ่านทั้งแบบ reflection และไฟล์ รวม subpath |
| E19 | WebSocket `websocket/` | คิว, ping, subprotocol, ปิด, auth | E4, E13, E9 | กลาง | echo, headers, query, `soap` ผ่าน, ปิดค้างตัดใน 5 วินาที |
| E20 | ตัวเทียบ `parity/wire/` | golden จากต้นแบบ + สคริปต์ Colab | E5 เพื่อรันจริง | กลาง | รันคำสั่งเดียวได้รายงานตรง/ต่างต่อกรณี |

ลำดับ: E0 ก่อนทุกอย่าง · ขนานได้ E1, E2, E6, E7, E17 · แล้ว E4→E5 · แล้ว E3, E8–E13 · แล้ว E15 · ปิดด้วย E14, E16, E18, E19
E0, E4, E5, E10, E12, E15, E17 ควรใช้ model และ effort สูงสุด และให้ agent อีกตัวตรวจ

## 6. คำถามถึง user

1. **บั๊กของต้นแบบ (ข้อ 3.10)** ก) แก้ทั้งหมดและจดรายการที่ต่าง ข) ลอกให้เหมือนทุกจุด — แนะนำ ก
2. **OAuth2 callback** ค่าเริ่มของ Bruno ผ่านเว็บ `oauth.usebruno.com` ซึ่งแอปใหม่รับกลับไม่ได้ ก) ใช้ localhost พอร์ตคงที่ ผู้ใช้ต้องเพิ่ม redirect URI ที่ผู้ให้บริการเอง ข) ให้ผู้ใช้วาง URL ที่ได้กลับมาเอง ค) ทำทั้งสอง — แนะนำ ค
3. **collection ที่ตั้งปิดตรวจ cert, client cert หรือ PAC** ก) ไม่ส่ง และบอกเหตุผล ข) ส่งต่อพร้อมคำเตือน — แนะนำ ก สำหรับ client cert และ PAC ส่วนปิดตรวจ cert ให้ส่งแบบตรวจปกติแล้วเสนอปุ่มเพิ่ม CA เมื่อไม่ผ่าน
4. **TLS 1.2 และ mTLS** งานที่ user ใช้จริงมี API แบบนี้ไหม ถ้ามี แอปจะใช้กับงานนั้นไม่ได้เลย และเป็นเหตุผลเดียวที่ควรทบทวนข้อตัดสิน "TLS ของ Blood ล้วน"
5. **token, cookie, secret เดิมของ Bruno** ก) ไม่ย้าย ให้กรอกใหม่ ข) เขียนตัวย้าย — แนะนำ ก เพราะเข้ารหัสผูกกับแอปเดิม
6. **ตัวรันแบบคำสั่ง** ใช้เครื่องยนต์เดียวกับแอป แม้ผลจะต่างจาก `bru run` เดิมตามข้อ 3.9 — แนะนำใช้ตัวเดียว

## ยังไม่ได้ตรวจ

คอมไพล์หรือรันอะไรบน Blood 0.0.26 · axios 1.21.0 กับ zstd · `pkg/tls/openssl` · การจดทะเบียน URL scheme ใน `ui.desktop` · gRPC ของ Blood ส่ง subpath ผ่าน `open_call` ได้หรือไม่ · `axios-ntlm` ของต้นแบบถอยไปใช้ NTLMv1 (ต้องมี DES) ในกรณีใดบ้าง · Windows และ Linux · บั๊กในข้อ 3.10 ไม่ได้รันยืนยัน
