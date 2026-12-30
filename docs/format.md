# รูปแบบไฟล์ของเรา รุ่น 1

ข้อความธรรมดา หนึ่ง request หนึ่งไฟล์ อ่านและแก้ด้วยมือได้ ใช้ชนิดข้อมูลใน `pkg/model/` (`API.md`)
เอกสารนี้คือข้อตกลงของตัวอ่านและตัวเขียน (A1) ตัวอย่างเต็มอยู่ข้อ 7 ตารางเทียบกับ Bruno อยู่ข้อ 8 ผลวัดอยู่ข้อ 9

## 1. หน้าตาโฟลเดอร์

```text
shop/
├── collection.api        ข้อมูลของ collection
├── collection.lua        สคริปต์ของ collection
├── environments/
│   ├── Production.api    หนึ่ง environment หนึ่งไฟล์
│   └── เครื่องทดสอบ.api
├── Log in.api            request
├── Log in.lua            สคริปต์ของ request นั้น
├── Orders/
│   ├── folder.api        ข้อมูลของโฟลเดอร์ ไม่มีก็ได้
│   ├── folder.lua
│   └── Create order.api
└── lib/
    └── sign.lua          สคริปต์ที่ไฟล์อื่นเรียกใช้
```

- ทุกชนิดใช้นามสกุล `.api` ชนิดจริงอยู่ในบรรทัดแรกของไฟล์
- workspace คือโฟลเดอร์ที่มี `workspace.api` · environment ระดับ workspace อยู่ใน `environments/` ข้างมัน
- `collection.lua` กับ `folder.lua` เป็นของ collection กับโฟลเดอร์เสมอ แม้ไม่มี `.api` คู่กัน
- `.lua` อื่นที่ไม่มี `.api` ชื่อเดียวกันคือสคริปต์ที่ใช้ร่วมกัน ถ้าในไฟล์มีฟังก์ชันอย่าง `pre_request()` แปลว่า request
  ถูกย้ายหรือลบจากนอกแอป ให้แจ้งผู้ใช้
- `.js` คือสคริปต์จาก Bruno ที่ยังไม่แปลง แสดงเป็นรายการพร้อมเหตุผลว่ายังใช้ไม่ได้
- ไม่อ่านโฟลเดอร์ที่ขึ้นต้นด้วยจุด, `node_modules` และโฟลเดอร์ที่อยู่ใน `ignore` ของ collection
- ไม่อ่าน ไม่เขียน และไม่ย้ายผ่านลิงก์ที่อยู่ข้างใน collection แม้โฟลเดอร์จะกลายเป็นลิงก์หลังเปิดแล้ว · ตัวโฟลเดอร์ collection เองเปิดผ่านลิงก์ได้

## 2. กติกาของข้อความ

ไฟล์มีบรรทัดแรก ส่วนหัว แล้วตามด้วยหมวด ดูแค่ตัวอักษรแรกที่ไม่ใช่ช่องว่างก็รู้ชนิดของบรรทัด

```text
ไฟล์   = [BOM] ชนิด เลขรุ่น NL { บรรทัด }
บรรทัด = ว่าง | "#" … | "[" หมวด "]" | "@" คำ [ ค่า ] | รั้ว | [ "~" ] ชื่อ ":" [ ค่า ]
ชื่อ    = ข้อความที่ไม่มี ":" | "ข้อความแบบ JSON"
ค่า     = ข้อความถึงท้ายบรรทัด | รั้ว
รั้ว     = backtick 3 ตัวขึ้นไป NL ไบต์อะไรก็ได้ NL backtick จำนวนเท่าเดิมทั้งบรรทัด
```

| ตัวแรก | คือ | ตัวอย่าง |
|---|---|---|
| (บรรทัดแรก) | ชนิดไฟล์และเลขรุ่น ต้องเป็นบรรทัดที่ 1 เสมอ ชนิดที่ไม่รู้จักคือ `Problem.WrongKind` | `http 1` |
| `#` | คอมเมนต์ทั้งบรรทัด ไม่มีคอมเมนต์ท้ายบรรทัด | `# ใช้กับลูกค้าเก่า` |
| `[` | เริ่มหมวด | `[headers]` |
| `@` | ข้อมูลเพิ่มของแถวถัดไป | `@description ส่งให้ gateway` |
| `~` | แถวที่ปิดไว้ | `~ X-Debug: 1` |
| `` ` `` | ข้อความยาวของหมวด | ดูด้านล่าง |
| อื่น ๆ | แถว `ชื่อ: ค่า` ชื่อจบที่ `:` ตัวแรก | `Accept: application/json` |

ช่องว่างและ tab หน้าบรรทัดไม่มีความหมาย บรรทัดว่างไม่มีความหมาย ชื่อหมวดและ key ของเราเป็นตัวเล็ก

**ค่าเขียนได้สองแบบ** ใช้เหมือนกันทุกที่ ทั้งหลัง `:` และหลัง `@คำ` ไม่มี escape ทั้งสองแบบ

1. **ตรง ๆ** ถึงท้ายบรรทัด ตัดช่องว่างและ tab หัวท้ายออก `#` `"` `\` ในค่าเป็นตัวอักษรธรรมดา จึงพิมพ์ `If-None-Match: "abc"` ได้ตามที่จะส่งจริง
2. **ข้อความยาว** ระหว่างรั้ว: ค่าที่เป็น backtick ล้วนตั้งแต่ 3 ตัวเปิดรั้ว ปิดด้วยบรรทัดที่มี backtick จำนวนเท่ากันพอดี เริ่มที่ต้นบรรทัด และไม่มีอะไรอื่น

````text
[vars]
public_key: ```
-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0
-----END PUBLIC KEY-----
```
````

ข้อความในรั้วคือทุกไบต์ระหว่างขึ้นบรรทัดหลังรั้วเปิดกับขึ้นบรรทัดก่อนรั้วปิด ไม่ escape ไม่ย่อหน้า ไม่ตัดช่องว่าง
ถ้าข้อความมีบรรทัดที่ขึ้นต้นด้วย backtick ตั้งแต่ 3 ตัว ตัวเขียนใช้รั้วที่ยาวกว่าบรรทัดนั้นหนึ่งตัว

**ตัวเขียนเลือกแบบอย่างไร** ค่าว่างเขียน `ชื่อ:` เฉย ๆ

- ค่าใช้รั้วเมื่อมีขึ้นบรรทัดหรือ CR, มีช่องว่างหรือ tab หัวท้าย, หรือเป็น backtick ล้วน 3 ตัวขึ้นไป นอกนั้นเขียนตรง ๆ
- ชื่อใส่เครื่องหมายคำพูดแบบ JSON เมื่อว่าง, มี `:` หรือตัวควบคุม, มีช่องว่างหัวท้าย, หรือขึ้นต้นด้วย `#` `[` `@` `~` `"` หรือ backtick: `"ขนาด: กรัม": 500`

**ค่าแบบพิเศษ**

- ใช่/ไม่ใช่เขียน `yes` `no` (อ่าน `true` `false` ได้)
- รายการสั้นคั่นด้วย `,` ตัวที่ว่างข้ามไป ตัวที่มี `,` อยู่ข้างในใส่เครื่องหมายคำพูดแบบ JSON ทีละตัว: `tags: smoke, "a, b"`
- ตัวเลือกใช้คำเดียวกับชื่อใน `pkg/model/` แบบ `snake_case` ยกเว้นที่ข้อ 5 บอกไว้ คำที่ไม่รู้จักเป็น `Problem.Syntax` ไม่เดาให้

**การเข้ารหัส** UTF-8 เท่านั้น ถ้าไบต์ไม่ถูกต้องให้แสดงว่าอ่านไม่ได้และห้ามบันทึกทับ (`Problem.NotText`) · BOM อ่านได้และคงไว้ ไฟล์ใหม่ไม่เขียน ·
ไฟล์เดียวใหญ่ได้ไม่เกิน 4 GB เพราะ `Span` เป็น `u32`

**ขึ้นบรรทัด** ไฟล์ใหม่ใช้ LF และจบด้วย LF · CR ที่อยู่ก่อน LF นอกรั้วไม่นับเป็นข้อมูลเสมอ · ในรั้วดูจากบรรทัดแรกของไฟล์

- บรรทัดแรกจบด้วย LF: CR ในรั้วเป็นข้อมูลจริงและคงไว้
- บรรทัดแรกจบด้วย CRLF (เช่นไฟล์ที่ Git แปลงให้บน Windows): ทุก CRLF ในรั้วอ่านเป็น LF รวมถึงตัวก่อนรั้วปิด และบรรทัดที่เขียนใหม่ใช้ CRLF
  จะเก็บ CR จริงลงไฟล์แบบนี้ต้องเปลี่ยนทั้งไฟล์เป็น LF ก่อน

**ซ้ำและไม่รู้จัก**

- ตาราง (`query` `path` `headers` `vars` `assert` `body.form` `body.multipart` `body.file` `proto.files` `proto.imports` และพารามิเตอร์เสริมของ OAuth 2.0) มีชื่อซ้ำได้ และเรียงตามไฟล์
- หมวดอื่นมี key ซ้ำไม่ได้ หนึ่งหมวดมีข้อความยาวได้ก้อนเดียว และทุกหมวดมีได้ครั้งเดียว ยกเว้น `example` `message` `certificate` `openapi` `provider.secret` `collection` `spec` ที่ขึ้นรายการใหม่ทุกครั้ง หมวดย่อย เช่น `example.headers` เป็นของ `example` ตัวล่าสุด
- key, หมวด และ `@คำ` ที่ไม่รู้จัก **ไม่ใช่ข้อผิดพลาด** ข้ามไปและคงไว้ในไฟล์
- บรรทัดที่ไม่มี `:`, รั้วที่ไม่ปิด, key หรือหมวดซ้ำ และ `@` ที่ไม่มีแถวตามมาในหมวดเดียวกัน เป็น `Problem.Syntax` พร้อมเลขบรรทัด ไฟล์ยังแสดงได้แต่บันทึกไม่ได้จนกว่าจะแก้
  merge conflict ที่ค้างอยู่นอกรั้วจึงไม่กลายเป็นข้อมูลเงียบ ๆ เพราะ `=======` ไม่มี `:`
- **รั้วที่ไม่ปิดกินไปจนจบไฟล์** แล้วหยุดอ่าน ห้ามกลับไปอ่านบรรทัดถัดจากรั้วเปิด: เนื้อ JSON จะกลายเป็นแถว และไฟล์ที่ตั้งใจแกล้งจะทำให้แอปค้าง (ข้อ 9)

**เลขรุ่น** เพิ่มเฉพาะเมื่อแอปรุ่นเก่าจะอ่านบรรทัดเดิมผิดความหมาย การเพิ่ม key หรือหมวดไม่ต้องเพิ่มเลข ไฟล์ที่เลขสูงกว่าที่รู้จักเปิดดูได้แต่บันทึกไม่ได้ (`Problem.TooNew`)

## 3. ข้อมูลเพิ่มของแถว

อยู่บรรทัดเหนือแถว หลายบรรทัดได้ ลำดับไม่สำคัญ

| เขียน | ใช้กับ | ความหมาย |
|---|---|---|
| `@description …` | ทุกแถวในตาราง | คำอธิบาย |
| `@bare` | `query` | ส่งชื่ออย่างเดียว ไม่มี `=` เช่น `?debug` มีผลเมื่อค่าว่าง |
| `@type number` | ตัวแปร | `number` `bool` `object` ไม่เขียนคือข้อความ |
| `@local` | ตัวแปรหลังได้ response | ใช้ได้เฉพาะ request นี้ |
| `@secret` หรือ `@secret ชื่อ` | ตัวแปร และช่องรหัสของ auth, proxy, certificate | ค่าอยู่ใน Keychain ดูข้อ 4 |
| `@file` | `body.multipart` | ค่าเป็นรายการไฟล์ ไม่ใช่ข้อความ |
| `@content_type image/png` | `body.multipart` `body.file` | ชนิดเนื้อหา |
| `@place header` | พารามิเตอร์เสริมของ OAuth 2.0 | `header` `query` `body` ไม่เขียนคือ `body` และในหมวด `authorization` คือ `query` |

คำอื่น หรือคำข้างบนที่ใช้กับแถวชนิดนั้นไม่ได้ เก็บไว้ใน `notes` ของแถวและคงอยู่ในไฟล์ · แถวที่ปิดยังเก็บข้อมูลเพิ่มครบ ·
ใน `body.file` เครื่องหมาย `~` แปลว่าไม่ใช่ไฟล์ที่เลือก

## 4. ค่าลับ

ไฟล์บอกได้แค่ว่า **มีค่าลับชื่ออะไร** ตัวค่าอยู่ใน Keychain

```text
[vars]
@secret
api_token:

[auth.basic]
username: robot
@secret billing robot password
password:
```

- ชื่อเดียวกันคือค่าเดียวกัน `@secret` เฉย ๆ คือใช้ชื่อของแถว
- พิมพ์รหัสใหม่ทับแล้วใช้ชื่อเดิม เว้นแต่ช่องหรือไฟล์อื่นใช้ชื่อนั้น · ชื่อใหม่ต้องไม่ซ้ำกับชื่อในไฟล์ไหนของ collection รวมโฟลเดอร์ที่ ignore
  และไม่ซ้ำกับชื่อที่ Keychain ยังเก็บไว้ให้โฟลเดอร์นี้ เพราะไฟล์ในถังขยะหรือบน Git branch อื่นอาจยังใช้อยู่
- ก่อนเขียนทับค่าใน Keychain แอปอ่านค่าเดิมไว้ให้ undo ถ้าอ่านไม่ได้จะไม่เขียนทับ
- ในไฟล์ environment แอปเขียน `@secret` เฉย ๆ เพราะ key มีชื่อ environment อยู่แล้ว จึงไม่มีที่ให้ชื่ออื่น: ตัวแปรที่เปลี่ยนให้อ้างค่าลับชื่ออื่นเขียนไม่ได้ (`Unsaved`)
  จนกว่าจะย้ายค่าใน Keychain มาอยู่ใต้ชื่อของตัวแปร · `@secret ชื่อ` ที่เขียนด้วยมืออ่านได้และคงไว้
- ที่อื่นแอปเขียนชื่อเสมอ เป็น `<ชื่อ request> <ช่อง>` ที่ไม่ซ้ำใน collection และไม่เปลี่ยนตามเมื่อย้ายหรือเปลี่ยนชื่อ request
- ทำสำเนา request ในแอปต้องตั้งชื่อใหม่แล้วคัดลอกค่า ไม่อย่างนั้นแก้ตัวหนึ่งแล้วอีกตัวเปลี่ยนด้วย
- key ใน Keychain คือ โฟลเดอร์ของ collection หรือ workspace บนเครื่องนี้ + environment (ว่างเมื่อไม่ได้อยู่ในไฟล์ environment) + ชื่อ **ห้ามใช้ id ที่อ่านจากไฟล์** เพราะ collection ปลอมจะอ้าง id ของ collection อื่นแล้วอ่านค่าลับของมันได้
- ผลที่ตามมา: เปลี่ยนชื่อ environment หรือย้ายโฟลเดอร์ในแอปต้องย้าย key ตาม ถ้าย้ายจาก Finder ค่าจะหาไม่เจอจนกว่าผู้ใช้จะบอกโฟลเดอร์เดิมหรือกรอกใหม่
- ช่องรหัสของ auth เขียนตรง ๆ ได้เมื่อนอก `{{…}}` ไม่มีตัวอักษรหรือตัวเลขเลย เช่น `{{user}}:{{password}}` (`Sensitive.from_text` ตัดสินให้)
- ถ้าใต้ `@secret` มีค่า หรือช่องรหัสมีค่าจริง ให้อ่านเป็น `Unsaved` และแจ้ง `Problem.PlainSecret` ที่บอกแค่เลขบรรทัด การบันทึกครั้งถัดไปต้องย้ายค่าเข้า Keychain ก่อน แล้วเหลือแค่ `@secret`
- ช่องรหัสในแถวที่ปิดด้วย `~` ไม่มีที่อยู่ใน `pkg/model/` ถ้ามีค่าจริงให้แจ้ง `Problem.PlainSecret` และไม่ยอมบันทึกจนกว่าผู้ใช้จะลบค่านั้นออกจากไฟล์
- เปิด collection บนเครื่องใหม่แล้ว Keychain ไม่มีค่า: แสดงว่าเครื่องนี้ยังไม่มีค่า ไม่ใช่ค่าว่าง

## 5. หมวดและ key ของแต่ละชนิด

เรียงตามลำดับที่ไฟล์ใหม่ใช้ ไฟล์ที่มีอยู่แล้วเรียงอย่างไรก็ได้และคงลำดับเดิม
key ที่ไม่มีในไฟล์ใช้ค่าเริ่มต้นใน `pkg/model/` ตัวเขียนไม่เพิ่ม key ที่ยังเป็นค่าเริ่มต้น ยกเว้น `name` `url` และ `method` ของ `http` ที่ไฟล์ใหม่มีเสมอ ·
`T` = หมวดที่มีข้อความยาวหลัง key ของมัน

**request**: `http 1` `graphql 1` `grpc 1` `websocket 1`

| หมวด | มีอะไร |
|---|---|
| ส่วนหัว | `name` `description` `seq` `tags` `parallel` `method` `url` `rpc` `stream` `proto` `auth` `body` |
| `query` `path` `headers` | ตาราง · `headers` ของ gRPC คือ metadata |
| `auth.basic` `auth.digest` `auth.wsse` | `username` `password` |
| `auth.bearer` · `auth.api_key` · `auth.ntlm` | `token` · `name` `value` `place` · `username` `password` `domain` |
| `auth.aws` | `access_key_id` `secret_access_key` `session_token` `service` `region` `profile` |
| `auth.edge_grid` | `access_token` `client_token` `client_secret` `base_url` `nonce` `timestamp` `headers_to_sign` `max_body_size` |
| `auth.oauth1` | `consumer_key` `consumer_secret` `access_token` `token_secret` `callback_url` `verifier` `method` `private_key` หรือ `private_key_file` `timestamp` `nonce` `version` `realm` `place` `body_hash` |
| `auth.oauth2` | `grant` `username` `password` `callback_url` `authorization_url` `token_url` `refresh_url` `client_id` `client_secret` `scope` `state` `pkce` `credentials` `token_id` `token_place` `token_prefix` `token_query` `token_source` `auto_fetch` `auto_refresh` |
| `auth.oauth2.authorization` `auth.oauth2.token` `auth.oauth2.refresh` | ตารางพารามิเตอร์เสริมของการเรียกแต่ละแบบ |
| `body.json` `body.text` `body.xml` `body.sparql` `body.graphql` `body.graphql.variables` | T |
| `body.form` `body.multipart` `body.file` | ตาราง · ชื่อแถวของ `body.file` คือ `file` |
| `message` (ซ้ำได้) | `name` `format` `selected` และ T |
| `vars.pre` `vars.post` | ตารางตัวแปรก่อนส่งและหลังได้ response |
| `assert` | ตาราง `นิพจน์: ตัวเทียบ ค่า` เช่น `res.status: eq 200` ต้องขึ้นต้นด้วยตัวเทียบหนึ่งใน 28 ตัวเสมอ |
| `javascript.<ช่วง>` | T · สคริปต์จาก Bruno ที่ยังไม่แปลง ช่วงคือชื่อฟังก์ชัน Lua เช่น `javascript.tests` |
| `settings` | `encode_url` `follow_redirects` `max_redirects` `timeout` `http_version` `forward_auth` `omit_headers` `keep_alive_ms` |
| `app` | `enabled` และ T |
| `docs` | T |
| `example` (ซ้ำได้) | `name` `description` `method` `url` `rpc` `stream` `proto` `body` แล้วตามด้วย `example.query` `example.path` `example.headers` `example.body.…` `example.message` |
| `example.response` | `status` เช่น `201 Created` (ไม่เขียนคือ `200 OK` · ข้อความที่มีช่องว่างหัวท้ายใช้รั้ว ช่องว่างตัวแรกหลังเลขคือตัวคั่น), `format` และ T คือเนื้อ response · แล้ว `example.response.headers` |

- `auth` คือ `inherit` (ไม่เขียน) `none` หรือชื่อท้ายหมวด: `basic` `bearer` `api_key` `digest` `ntlm` `wsse` `aws` `oauth1` `oauth2` `edge_grid`
- `body` คือ `none` (ไม่เขียน) หรือชื่อท้ายหมวด: `json` `text` `xml` `sparql` `graphql` `form` `multipart` `file` · ของ `graphql` ไม่เขียนคือ `graphql`
- `method` ไม่เขียนคือ `GET` ของ `graphql` คือ `POST`
- `parallel: yes` คือส่งพร้อมตัวอื่นได้ `no` คือต้องรันเดี่ยว ไม่เขียนคือดูโฟลเดอร์แล้วดู method
- `http_version` คือ `auto` `1.1` `2` ไม่เขียนคือใช้ของคอลเลกชัน (`[http]`) แล้วของแอป ซึ่งคือ `auto`
- `timeout` เป็นมิลลิวินาทีหรือ `never` (`0` อ่านเป็น `never`) ไม่เขียนคือใช้ของแอป · `stream` คือ `unary` `client_stream` `server_stream` `bidi_stream`
- `seq` เป็นเลขทศนิยมได้ถึง 6 ตำแหน่ง ย้าย request ไปแทรกระหว่าง 2 กับ 3 จะได้ 2.5 และแก้ไฟล์เดียว · ลำดับบนจอคือโฟลเดอร์, app, request แต่ละพวกเรียงตาม `seq` แล้วชื่อ ตัวที่ไม่มี `seq` อยู่ท้ายพวก (`Item.order`)
- สคริปต์ Lua ไม่อยู่ในไฟล์นี้ อยู่ใน `.lua` ชื่อเดียวกัน

**ชนิดอื่น**

| บรรทัดแรก | ส่วนหัว | หมวด |
|---|---|---|
| `app 1` | `name` `seq` `tags` | `app` |
| `folder 1` | `name` `seq` `tags` `parallel` `auth` | `headers` `auth.…` `vars.pre` `vars.post` `javascript.…` `docs` |
| `collection 1` | `name` `version` `auth` (ไม่เขียนคือ `none`) `ignore` | เหมือนโฟลเดอร์ แล้วเพิ่มตารางถัดไป |
| `environment 1` | `name` `color` `extends` (รายการ `name` ของ environment อื่น) | `vars` · `provider`: `kind` · `provider.secret` (ซ้ำได้): `name` และ key ของผู้ให้บริการ |
| `workspace 1` | `name` | `collection` (ซ้ำได้): `name` `path` `remote` · `spec` (ซ้ำได้): `name` `path` · `docs` |

| หมวดของ collection | key |
|---|---|
| `presets` | `kind` `url` `environment` |
| `scripts` | `flow` (`sandwich` `sequential`) `roots` |
| `http` | `version` `graphql_version` เป็น `auto` `1.1` `2` ไม่เขียนคือใช้ของแอป |
| `proxy` | `mode` (`inherit` `off` `custom`) `protocol` `host` `port` `auth_enabled` `username` `password` `bypass` |
| `certificate` (ซ้ำได้) | `domain` `cert` `key` หรือ `pfx` · `passphrase` `enabled` |
| `proto.files` `proto.imports` | แถวชื่อ `path` ปิดด้วย `~` ได้เฉพาะ `proto.imports` |
| `openapi` (ซ้ำได้) | `source` `group` `auth` `name_from` `last_sync` `spec_hash` `auto_check` `check_every` |

## 6. บันทึกเฉพาะส่วนที่แก้

`source` ในเอกสารคือไฟล์ที่อ่านมาทุกไบต์ และ `origin` ของแถวคือช่วงไบต์ของ **หน่วย** นั้นใน `source`

- **แถว**: ตั้งแต่ `@` บรรทัดแรกของแถว (หรือตัวแถวเองถ้าไม่มี `@`) ไปจนจบขึ้นบรรทัดของแถวหรือของรั้วปิด รวมคอมเมนต์ที่ติดอยู่ข้างบนโดยไม่มีบรรทัดว่างคั่น
- **หมวดที่ซ้ำได้**: ตั้งแต่ `[ชื่อหมวด]` ถึงจบหมวดย่อยสุดท้าย รวมคอมเมนต์ที่ติดอยู่ข้างบนแบบเดียวกัน

ตัวเขียนอ่าน `source` ใหม่ แล้วเทียบกับข้อมูลที่จะบันทึก จึงไม่ต้องมีธงว่าอะไรถูกแก้

1. ไม่มีอะไรต่าง → คืน `source` เดิมทุกไบต์
2. ค่าของ key ต่าง → เขียนทับเฉพาะค่าในบรรทัดนั้น ลำดับ ช่องว่าง และคอมเมนต์คงเดิม · กลับไปเป็นค่าเริ่มต้น → ลบบรรทัดนั้น เว้นแต่เป็น key ที่ไฟล์ใหม่มีเสมอ
3. แถวที่ `origin` ไม่ว่างและเหมือนเดิม → คัดลอกทั้งหน่วย · ต่าง → แก้เฉพาะบรรทัดที่ต่างในหน่วย
4. แถวที่ `origin` ว่าง → เขียนใหม่ต่อจากแถวก่อนหน้า · หน่วยที่ไม่มีแถวไหนอ้างถึง → ลบทั้งหน่วย รวมคอมเมนต์ที่ติดอยู่ · ลำดับแถวเปลี่ยน → ย้ายทั้งหน่วย · แถวที่ไม่มีช่อง `origin` เช่น `proto.files` จับคู่ด้วยค่า
5. หมวดที่ยังไม่มี → แทรกก่อนหมวดแรกที่อยู่หลังมันตามลำดับในข้อ 5 คั่นด้วยบรรทัดว่างหนึ่งบรรทัด · หมวดที่ไม่เหลือแถว → ลบหัวหมวดด้วย เว้นแต่ยังมีคอมเมนต์หรือสิ่งที่ไม่รู้จักค้างอยู่
6. ตรวจก่อนว่าไฟล์บนดิสก์ยังเป็น `source` เดิม แล้วเขียนแบบสลับทั้งไฟล์ในขั้นเดียว (`Files.replace`) โปรแกรมอื่นเขียนแทรกระหว่างนั้นได้ไฟล์ของมันคืน และเราแจ้ง `Changed` · ไฟล์ใหม่ใช้ `Files.create` ซึ่งไม่ทับของที่มีอยู่ · ดิสก์ที่สลับชื่อสองไฟล์ไม่ได้ (HFS+, exFAT, FAT) ทำได้แค่ตรวจซ้ำก่อนเขียนทันที
7. `.lua` เขียนเมื่อ `Script.lua` ต่างจาก `Script.lua_source` เท่านั้น
8. งานที่แตะหลายไฟล์ (บันทึกพร้อมสคริปต์ สร้าง ทำสำเนา เปลี่ยนชื่อ ย้าย เรียงใหม่ ลบ) เสร็จครบหรือไม่เกิดเลย ขั้นไหนพลาดให้ย้อนขั้นก่อนหน้า ถ้าแอปดับกลางทาง การเปิด collection นั้นครั้งถัดไปจะย้อนให้ หรือทำต่อจนจบเมื่อมีไฟล์ถูกแทนที่หรือลบไปแล้ว เพราะแผนไม่เก็บข้อความเดิม แผนอยู่ใน **ข้อมูลของแอป** ห้ามเก็บใน collection เพราะ collection ของคนอื่นจะสั่งแอปย้ายหรือเขียนไฟล์ได้

คอมเมนต์ที่อยากให้เป็นของทั้งหมวด ให้เว้นบรรทัดว่างก่อนแถวแรก

### ชื่อไฟล์

`name` ในไฟล์คือชื่อที่แสดง ถ้าไม่มีให้แสดงชื่อไฟล์ · แอปตั้งชื่อไฟล์จากมันตอนสร้างและตอนเปลี่ยนชื่อ เว้นแต่ผู้ใช้ตั้งชื่อไฟล์เองแบบใน Bruno · แก้ `name` ด้วยมือไม่ย้ายไฟล์

1. แปลงเป็น Unicode **NFC** ห้าม NFKC เพราะแยก `ำ` ออกเป็นสองตัว
2. เปลี่ยน `/ \ : * ? " < > |` และตัวควบคุมเป็น `-` · macOS ห้ามแค่ `/` และ NUL แต่ `:` แสดงเป็น `/` ใน Finder และที่เหลือ clone บน Windows ไม่ได้
3. ตัดช่องว่างและจุดที่หัวท้าย และ `-` ที่หัว ไม่เหลืออะไรใช้ `untitled`
4. ตัดให้เหลือไม่เกิน 200 ไบต์ตรงรอยต่อของตัวอักษรที่ตาเห็น ไม่ให้สระหรือวรรณยุกต์หลุดจากพยัญชนะ
5. ถ้าเป็นชื่อสงวน หรือซ้ำกับชื่อที่มีในโฟลเดอร์โดยไม่สนตัวพิมพ์เล็กใหญ่และ NFC/NFD → เติม `-2`, `-3`, … ชื่อที่แสดงไม่เปลี่ยน

ชื่อสงวน (`is_reserved`) คือ `collection` `folder` ตาม Q5 และที่เพิ่มเองคือ `workspace` `environments` `node_modules` เพราะมีความหมายอยู่แล้ว
กับชื่ออุปกรณ์ของ Windows (`CON` `PRN` `AUX` `NUL` `COM0`–`COM9` `LPT0`–`LPT9`) เพราะ clone ที่นั่นไม่ได้

วัดบนเครื่องนี้ (APFS, 2026-12-29): ชื่อยาวได้ 255 หน่วย UTF-16 ไม่ใช่ 255 ไบต์ ไทย 255 ตัวจึงผ่าน แต่ Linux รับแค่ 255 ไบต์ ข้อ 4 จึงคิดเป็นไบต์และเผื่อที่ให้นามสกุลกับไฟล์ชั่วคราว ·
`Login` กับ `login` เป็นไฟล์เดียวกัน · `é` แบบ NFC กับ NFD เป็นไฟล์เดียวกัน · `กิ่` กับ `ก่ิ` (สลับลำดับสระกับวรรณยุกต์) เป็นคนละไฟล์

## 7. ตัวอย่างเต็ม

ข้อมูลทั้งหมดแต่งขึ้น

**`Log in.api`** — JSON, แถวที่ปิด, คอมเมนต์, เอกสารที่มีรั้วข้างใน และ response ตัวอย่าง

`````text
http 1
name: Log in
description: Gets the token every other request uses
seq: 1
tags: auth, smoke
method: POST
url: {{host}}/v1/sessions
auth: none
body: json

[headers]
Accept: application/json
# The first version of the gateway asked for this
@description Remove after the move
~ X-Client: shop-app

[body.json]
```
{
  "email": "{{email}}",
  "password": "{{password}}"
}
```

[vars.post]
token: res.body.token

[assert]
res.status: eq 201
res.body.token: isString

[settings]
timeout: 5000

[docs]
````
# Log in

The answer looks like this:

```json
{ "token": "made-up" }
```
````

[example]
name: Created
method: POST
url: {{host}}/v1/sessions
body: json

[example.body.json]
```
{ "email": "ann@shop.test", "password": "made-up" }
```

[example.response]
status: 201 Created
format: json
```
{ "token": "made-up" }
```

[example.response.headers]
Content-Type: application/json
`````

**`Orders/Open orders.api`** — GraphQL หลายบรรทัด

`````text
graphql 1
name: Open orders
seq: 1
url: {{host}}/graphql

[headers]
X-Tenant: {{tenant}}

[body.graphql]
```
query OpenOrders($first: Int!, $after: String) {
  orders(first: $first, after: $after, status: OPEN) {
    nodes {
      id
      # with tax
      total
    }
    pageInfo { hasNextPage endCursor }
  }
}
```

[body.graphql.variables]
```
{
  "first": 20,
  "after": null
}
```

[vars.post]
@local
cursor: res.body.data.orders.pageInfo.endCursor

[assert]
res.body.errors: isUndefined
res.body.data.orders.nodes: isArray
`````

**`เพิ่มสินค้าน้ำผึ้ง.api`** — ภาษาไทย, ส่งไฟล์, ชื่อที่ต้องใส่เครื่องหมายคำพูด และค่าลับของ auth

`````text
http 1
name: เพิ่มสินค้าน้ำผึ้ง
description: ส่งรูปพร้อมข้อมูลสินค้า
seq: 2.5
tags: สินค้า, รูปภาพ
parallel: no
method: POST
url: {{host}}/v1/products
auth: basic
body: multipart

[query]
หมวด: ของกิน
~ ทดลอง: ใช่

[auth.basic]
username: ร้านค้า
@secret เพิ่มสินค้า basic password
password:

[body.multipart]
ชื่อ: น้ำผึ้งดอกลำไย
"ขนาด: กรัม": 500
รายละเอียด: ```
เก็บจากสวนลำไยที่ลำพูน
ไม่ผสมน้ำตาล
```
@file
@content_type image/jpeg
@description ไม่เกิน 2 MB ต่อรูป
รูป: images/ขวด.jpg, images/ฉลาก.jpg

[assert]
res.status: eq 201
res.body.ชื่อ: contains น้ำผึ้ง
`````

**`environments/Production.api`** — ค่าลับมีแต่ชื่อ, ชนิดของค่า และค่าหลายบรรทัด

`````text
environment 1
name: Production
color: #c0392b
extends: Base

[vars]
host: https://api.shop.test
@type number
page_size: 50
@secret
@description Ask the platform team
api_token:
~ old_host: https://old.shop.test
public_key: ```
-----BEGIN PUBLIC KEY-----
bWFkZS11cC1rZXk=
-----END PUBLIC KEY-----
```

[provider]
kind: vault

[provider.secret]
name: db_password
path: kv/data/shop
key: password
`````

**`collection.api`**

`````text
collection 1
name: Shop
version: 1.4.0
auth: oauth2
ignore: dist, coverage

[headers]
Accept-Language: th

[auth.oauth2]
grant: client_credentials
token_url: {{host}}/oauth/token
client_id: shop-app
@secret oauth client secret
client_secret:
scope: orders:read orders:write

[auth.oauth2.token]
audience: https://api.shop.test

[vars.pre]
tenant: thailand

[docs]
```
# Shop

Start with **Log in**.
```

[presets]
url: {{host}}
environment: Production

[proxy]
mode: custom
host: 127.0.0.1
port: 3128
bypass: localhost, 127.0.0.1

[certificate]
domain: api.shop.test
cert: certs/client.pem
key: certs/client.key
@secret client certificate
passphrase:

[proto.imports]
path: protos/common
~ path: protos/old
`````

## 8. ทุก field ของ Bruno ไปอยู่ที่ไหน

ที่มา: `bruno-schema-types`, `bruno-schema`, `bruno-lang/v2`, `bruno-filestore`, `bruno-electron/src/utils/workspace-config.js` ที่ commit `820a6da8d`
ชื่อฝั่ง Bruno เป็นชื่อในหน่วยความจำ `.bru` และ `.yml` ใช้ชื่ออื่นบ้างแต่อ่านแล้วได้ชื่อเหล่านี้

**ทุก item**

| Bruno | `pkg/model/` | ในไฟล์ |
|---|---|---|
| `type` = `http-request` `graphql-request` `grpc-request` `ws-request` | `Request.kind` | บรรทัดแรก |
| `type` = `folder` และ `root` | `Folder` | โฟลเดอร์ และ `folder.api` |
| `type` = `js` และ `fileContent` | `ScriptFile` | ไฟล์ `.js` เดิมทุกไบต์ มีป้ายว่ายังไม่แปลง |
| `type` = `app` | `AppFile` | `app 1` |
| `name` `description` `tags` | ชื่อเดียวกัน | ส่วนหัว |
| `seq` | `Seq` | `seq` · ตัวนำเข้าเรียงตามกติกาของ Bruno ก่อน แล้วแจกเลขใหม่ตามลำดับที่เห็น เพราะโฟลเดอร์ที่ไม่มี `seq` ของ Bruno แทรกอยู่ระหว่างตัวที่มี |
| `items` `filename` `pathname` | `Item.parent` `Item.path` | ที่อยู่ของไฟล์ |
| `app.code` `app.enabled` | `Request.app` | `[app]` |
| `examples` | `Request.examples` | `[example]` |
| `settings` | `Request.settings` | `[settings]` |

**แถว**

| Bruno | `pkg/model/` | ในไฟล์ |
|---|---|---|
| `name` `value` `enabled` `description` | `Pair` | `ชื่อ: ค่า`, `~`, `@description` |
| `annotations[].name` `.value` | `notes` | `@ชื่อ ค่า` · Bruno ห้ามช่องว่างในชื่ออยู่แล้ว จึงเขียนได้ทุกชื่อ |
| `params[].type` = `query` `path` | `query_params` `path_params` | `[query]` `[path]` |
| `multipartForm[].type` `.value` `.contentType` | `Part.value` `.content_type` | `@file`, `@content_type` |
| `file[].filePath` `.contentType` `.selected` | `BodyFile` | แถว `file` ใน `[body.file]`, `~` |
| `vars.req[]` `vars.res[]`: `value` `dataType` `local` | `pre_vars` `post_vars` | `[vars.pre]` `[vars.post]`, `@type`, `@local` |
| `assertions[]`: `name` `operator` `value` | `Assertion.expression` `.operator` `.value` | `[assert]` |

**request**

| Bruno | `pkg/model/` | ในไฟล์ |
|---|---|---|
| `url` `method` `headers` | ชื่อเดียวกัน | `url` `method` `[headers]` |
| gRPC `method` `methodType` `protoPath` | `Grpc.method` `.kind` `.proto_path` | `rpc` `stream` `proto` |
| gRPC `headers` (metadata) | `Request.headers` | `[headers]` |
| `body.mode` `json` `text` `xml` `sparql` | `Body` | `body`, `[body.json]` … |
| `body.graphql.query` `.variables` | `Body.graphql` | `[body.graphql]` `[body.graphql.variables]` |
| `body.formUrlEncoded` `multipartForm` `file` | `Body.form` `parts` `files` | `[body.form]` `[body.multipart]` `[body.file]` |
| `body.grpc[]`: `name` `content` | `Request.messages` | `[message]` |
| `body.ws[]`: `name` `type` `content` `selected` | `Request.messages` | `[message]` |
| `script.req` `script.res` `tests` | `Script.javascript` จนกว่าจะแปลง แล้วเป็น `Script.lua` | `[javascript.pre_request]` `[javascript.post_response]` `[javascript.tests]` แล้วเป็น `.lua` |
| `script.beforeCallStart` `beforeMessageSend` `afterMessageReceive` `afterCallEnd` | เหมือนแถวบน | `[javascript.before_call_start]` … |
| `docs` | `docs` | `[docs]` |
| `settings.encodeUrl` `followRedirects` `maxRedirects` `omitHeaders` | `Settings` | `encode_url` `follow_redirects` `max_redirects` `omit_headers` |
| `settings.timeout`: เลข, `0`, `'inherit'` | `Timeout.Millis` `Never` `Inherit` | เลข, `never`, ไม่เขียน |
| `settings.forwardAuthorizationHeader` | `Settings.forward_auth` | `forward_auth` |
| WebSocket `settings.timeout` `keepAliveInterval` | `Settings.timeout` `.keep_alive_ms` | `timeout` `keep_alive_ms` |

**ค่าเริ่มต้นไม่เท่ากัน** ตัวนำเข้าต้องอ่านค่าที่ Bruno ใช้จริงก่อน แล้วเขียนทุกค่าที่ต่างจากของเรา

- `encodeUrl` ที่ขาดไปในหมวด settings: `.bru` คือปิด `.yml` คือเปิด · ไม่มีหมวด settings เลย: ปิดทั้งสองแบบ · ของเราคือเปิด
- `timeout` ที่ขาดไปในหมวด settings คือ `0` ทั้งสองแบบ · WebSocket ใน `.bru` ที่ไม่มีหมวด settings ใช้ 30000 แต่ `.yml` ใช้ `0`
- ข้อยกเว้น: `forwardAuthorizationHeader` ที่ขาดไป Bruno ส่งต่อ แต่ของเราไม่ส่ง (Q21) ให้ใส่ในรายงาน ไม่เปิดให้เอง

**auth** ค่าที่กรอกไว้ของทุก mode เก็บครบ ช่องที่มี 🔒 เป็น `Sensitive`

| Bruno | `pkg/model/` | ในไฟล์ |
|---|---|---|
| `mode` | `Auth.mode` | `auth` |
| `basic` `digest` `wsse`: `username` `password`🔒 | `Login` | `[auth.basic]` `[auth.digest]` `[auth.wsse]` |
| `bearer.token`🔒 | `Auth.bearer` | `[auth.bearer]` |
| `ntlm`: `username` `password`🔒 `domain` | `Ntlm` | `[auth.ntlm]` |
| `apikey`: `key` `value`🔒 `placement` | `ApiKey.name` `.value` `.place` | `[auth.api_key]` |
| `awsv4`: `accessKeyId` `secretAccessKey`🔒 `sessionToken`🔒 `service` `region` `profileName` | `AwsV4` (`region_name`, `profile`) | `[auth.aws]` ใช้ key `region` |
| `akamaiEdgegrid`: `accessToken`🔒 `clientToken`🔒 `clientSecret`🔒 `baseURL` `nonce` `timestamp` `headersToSign` `maxBodySize` | `EdgeGrid` | `[auth.edge_grid]` |
| `oauth1`: `consumerKey` `consumerSecret`🔒 `accessToken` `accessTokenSecret`🔒 `callbackUrl` `verifier` `signatureMethod` `timestamp` `nonce` `version` `realm` `placement` `includeBodyHash` | `Oauth1` (`token_secret` `method` `place` `body_hash`) | `[auth.oauth1]` |
| `oauth1.privateKey`🔒 กับ `privateKeyType` | `PrivateKey.Text` หรือ `.File` | `private_key` หรือ `private_key_file` |
| `oauth2`: `grantType` `username` `password`🔒 `callbackUrl` `authorizationUrl` `accessTokenUrl` `refreshTokenUrl` `clientId` `clientSecret`🔒 `scope` `state` `pkce` | `Oauth2` (`grant` `token_url` `refresh_url`) | `[auth.oauth2]` |
| `oauth2`: `credentialsPlacement` `credentialsId` `tokenPlacement` `tokenHeaderPrefix` `tokenQueryKey` `tokenSource` `autoFetchToken` `autoRefreshToken` | `credentials` `token_id` `token_place` `token_prefix` `token_query` `token_source` `auto_fetch` `auto_refresh` | ชื่อเดียวกับ `pkg/model/` |
| `oauth2.additionalParameters.authorization` `token` `refresh`: `name` `value` `sendIn` `enabled` | `authorization_extras` `token_extras` `refresh_extras` | `[auth.oauth2.authorization]` `[auth.oauth2.token]` `[auth.oauth2.refresh]`, `@place` |

**example**

| Bruno | `pkg/model/` | ในไฟล์ |
|---|---|---|
| `name` `description` | ชื่อเดียวกัน | `[example]` |
| `type` | ชนิดเดียวกับ request ที่มันอยู่ | – |
| `request.url` `method` `params` `headers` `body` | ชื่อเดียวกับใน `Request` | `[example]` `[example.query]` … |
| ของ gRPC และ WebSocket: `request.method` `body.grpc` `body.ws` | `Example.grpc` `.messages` | `rpc`, `[example.message]` |
| `response.status` `statusText` | `ExampleResponse.status` `.status_text` | `status: 201 Created` |
| `response.headers` | `.headers` | `[example.response.headers]` |
| `response.body.type` `content` | `.format` `.body` | `format` และข้อความใน `[example.response]` · `binary` เป็น Base64 |

**โฟลเดอร์และ collection**

| Bruno | `pkg/model/` | ในไฟล์ |
|---|---|---|
| `root.meta.name` `seq` `tags` | `Folder` | ส่วนหัวของ `folder.api` |
| `root.request.headers` `auth` `vars` `script` `tests` | `Folder.defaults` `Collection.defaults` | หมวดเดียวกับ request |
| `root.docs` | `docs` | `[docs]` |
| `brunoConfig.name` | `Collection.name` | `name` |
| `version` (`.yml`) หรือ `collectionVersion` (`bruno.json`) | `Collection.version` | `version` |
| `ignore` | `Config.ignore` | `ignore` |
| `presets.requestType` `requestUrl` `defaultEnvironment` | `Presets` | `[presets]` |
| `scripts.flow` `additionalContextRoots` | `Config.flow` `.script_roots` | `[scripts]` |
| `requestSettings.http.httpVersion` `graphql.httpVersion` | `Config.http_version` `.graphql_version` | `[http]` |
| `proxy.inherit` `disabled` | `Proxy.mode` | `mode` |
| `proxy.config`: `protocol` `hostname` `port` `bypassProxy` `auth.username` `.password`🔒 `.disabled` | `Proxy` | `[proxy]` |
| `clientCertificates.certs[]`: `domain` `type` `certFilePath` `keyFilePath` `pfxFilePath` `passphrase`🔒 `disabled` | `Certificate` | `[certificate]` |
| `protobuf.protoFiles[].path` · `importPaths[].path` `enabled` | `Config.proto_files` `.import_paths` | `[proto.files]` `[proto.imports]` |
| `openapi[]`: `sourceUrl` `groupBy` `authPlacement` `requestNameSource` `lastSyncDate` `specHash` `autoCheck` `autoCheckInterval` | `OpenapiSync` | `[openapi]` |

**environment และ workspace**

| Bruno | `pkg/model/` | ในไฟล์ |
|---|---|---|
| `environments[]` | `Environment` | หนึ่งไฟล์ใน `environments/` |
| `name` `color` `extends` (ข้อความหรือรายการ) | ชื่อเดียวกัน | ส่วนหัว |
| `variables[]`: `name` `value` `enabled` `description` `dataType` `annotations` | `Variable` | `[vars]` |
| `variables[].secret` | `Variable.secret` | `@secret` |
| `externalSecrets.type` · `variables[]`: `name` และ key อื่น | `SecretProvider` `ExternalSecret` | `[provider]` `[provider.secret]` |
| `workspace.yml`: `info.name` `docs` | `Workspace` | `name` `[docs]` |
| `collections[]`: `name` `path` `remote` · `specs[]`: `name` `path` | `Link` | `[collection]` `[spec]` |

**ที่เก็บไม่ได้หรือไม่เก็บ**

| Bruno | เพราะ |
|---|---|
| `uid` `itemUid` ทุกตัว | สร้างใหม่ทุกครั้งที่เปิด (`Id`) |
| ค่าของตัวแปรลับ (`$00:` `$01:` ในข้อมูลของแอป Bruno) | เข้ารหัสด้วยกุญแจของ Bruno ผู้ใช้ต้องกรอกใหม่ ตัวนำเข้าบอกได้แค่ชื่อ |
| `activeEnvironmentUid` `runnerResult` `runtimeVariables` `workspaceProcessEnvVariables` | เป็นสถานะของแอป ไม่ใช่ของ collection |
| `size` `filesCount` `exists` | คิดใหม่ตอนเปิด |
| `version: "1"` `opencollection` `type: collection` `type: workspace` `info.type` | แทนด้วยบรรทัดแรก |
| `variables[].type` ของ environment, และใน `.yml`: `bundled` `docs.type` `selector.method` `protoFiles[].type` | มีค่าเดียวเสมอ ไม่มีข้อมูล |
| annotation ที่ชื่อชนกับ `@คำ` ของเราในแถวชนิดเดียวกัน เช่น `@secret` บนตัวแปร | จะเปลี่ยนความหมาย ไม่เขียนลงไฟล์ ใส่ในรายงาน |
| `null` กับข้อความว่าง และ `@คำ` กับ `@คำ('')` | อ่านเป็นว่างเหมือนกัน |
| `proxy.inherit` เมื่อ `disabled` เป็นจริงด้วย | ปิดอยู่แล้วเหลือแค่ `off` ค่าอื่นของ proxy ยังอยู่ |
| `ws.methodType` ใน `.bru` | Bruno เองไม่ใช้ |
| `settings` ของ item ชนิด `app` | ไม่มีผลกับหน้าแบบนี้ |
| ชนิดข้อความ WebSocket นอกจาก `json` `xml` `text` และ `httpVersion` ที่ไม่รู้จัก | อ่านเป็น `text` และ `inherit` แล้วใส่ในรายงาน |
| key ใน `.bru` และ `.yml` ที่ Bruno เองไม่อ่าน | ใส่ในรายงาน ไฟล์ต้นทางไม่ถูกแตะ |

ไฟล์ mock server เป็นของ X4 และ `.env` ใช้รูปแบบเดิม จึงไม่อยู่ในตาราง

## 9. ทำไมใช้รั้ว และความเร็วที่วัดได้

เทียบสองแบบในการเก็บข้อความยาว ด้วยตัวอ่านบรรทัดตัวเดียวกัน (`pkg/model/scan_tests.blood`, `scan_bench_tests.blood`)

- **รั้ว** (ใช้แบบนี้): ข้อความอยู่ในไฟล์ตรงตามจริง คัดลอกและวางได้ทันที อ่านเป็นช่วงเดียวโดยไม่ต้องสร้างสตริงใหม่
- **ย่อหน้าสองช่อง** แบบ `.bru`: ไม่ต้องมีบรรทัดปิด แต่ต้องถอดย่อหน้าทีละบรรทัด และวางข้อความจากที่อื่นลงไปตรง ๆ ไม่ได้

| ไฟล์ | รั้ว | ย่อหน้า |
|---|---|---|
| request ทั่วไป 1.3 KB มี body 12 บรรทัด | 4,015 MB/s (0.32 µs) | 3,417 MB/s |
| body 1 MB, 14,000 บรรทัด | 43,078 MB/s | 10,148 MB/s |
| ข้อความ 1 MB ที่ครึ่งหนึ่งเป็น backtick (ช้าที่สุดเท่าที่ลอง) | 284 MB/s | – |
| ไฟล์แกล้ง 28 KB: รั้วเปิด 4,000 อันที่ไม่มีอันไหนปิด | 957 MB/s | – |

Apple M4, `-O3`, ค่ากลางจาก `tools/queue.sh alone tools/blood.sh bench -k bench_scan pkg/model` วันที่ 2026-12-29 · ไม่จอง heap เลย บังคับด้วย `@budget(max_heap_allocs: 0)`

- เป้าคือ 200 MB/s ขึ้นไป ตัวเลขนี้คือการแยกบรรทัดและคัดลอก body เท่านั้น **ยังไม่รวมการสร้าง `Request`** A1 ต้องวัดตัวอ่านจริงอีกครั้ง
- ไฟล์แกล้งเคยใช้ 55 ms (0.51 MB/s) และช้าลงเป็นกำลังสองตามขนาดไฟล์ เมื่ออ่านต่อจากบรรทัดถัดไปหลังเจอรั้วที่ไม่ปิด จึงมีกฎว่ารั้วที่ไม่ปิดกินไปจนจบไฟล์

## 10. Mock server (X4)

หนึ่งไฟล์ต่อ server ที่ `<workspace หรือ collection>/mocks/<ชื่อ>.api` ใช้กติกาข้อ 2 และ 6
บรรทัดแรกคือ `mock 1` รุ่นที่สูงกว่าเปิดอ่านได้อย่างเดียว

````text
mock 1
name: Local pets

[vars]
port: 4000
delay: 25
auto_start: false

[example]
name: Found
method: GET
url: /pets/:id

[example.rules]
operation: all
@source path
@key id
@operator eq
rule: 7

[example.response]
status: 200 OK
format: json
```
{"id":7}
```
[example.response.headers]
X-Source: local

[example]
name: Missing
url: /pets/:id

[example.response]
status: 404 Not Found
format: text
```
Missing pet
```
````

- `[vars]` มี `port` (0–65535 เริ่ม 4000, 0 ให้ระบบเลือก), `delay` (มิลลิวินาที เริ่ม 0), `auto_start` (เริ่ม false)
- หนึ่ง `[example]` ต่อคำตอบ ใช้หมวดเดิมของ request เพื่อใช้ตัวอ่านและตัวเขียนเดียวกัน
  จัดกลุ่มด้วย `method` (เริ่ม GET) และ `url` (path เริ่ม /) ตามลำดับที่เจอ คำตอบชื่อไม่ซ้ำกันทั้งไฟล์
- ใน mock เท่านั้น `[example.rules]` คือตารางเงื่อนไขของคำตอบ `operation` เป็น `all` (ค่าเริ่มต้น) หรือ `any`
  แต่ละแถว `rule` เก็บค่าที่คาด พร้อม `@source` (header, query, body หรือ path), `@key` และ `@operator` (เริ่ม equals)
  แถวปิดและแถวที่ไม่มี source ไม่มีผล ถ้าไม่มีเงื่อนไขที่ทำงานใช้เป็นคำตอบสำรอง
- `[example.response]` และ `[example.response.headers]` ตามข้อ 5 ค่าเริ่มต้น 200 OK และ json ใช้รั้วกับ body
  เก็บคำที่ยังไม่รู้จักและคอมเมนต์ตามข้อ 6
