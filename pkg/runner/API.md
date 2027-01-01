# runner

## `runner.plan` และ `runner.batch` สำหรับ CLI และหน้ารัน

```blood
let suite = runner.plan.load(tree.items, move context, selection)
let stop = runner.batch.Stop.new()
defer stop.release()
let summary = runner.batch.run(suite, options, stop)
```

- `load(items: Vec<model.Item>, move context: request.prepare.Context, chosen: Selection) -> Suite` ใช้ `model.contract.Files` กับ `request.prepare.Context` ที่มี root, collection, environment และ options อ่านไฟล์ที่เลือกกับโฟลเดอร์แม่ครั้งเดียว
- `runner.plan.Selection {}` เลือกทั้งหมด กำหนด `folders` หรือ `requests` ด้วยรายการ `model.Id` ตามลำดับที่เลือก เริ่มต้น `recursive: true`
- `places(items: Vec<model.Item>, chosen: Selection) -> Vec<u64>` คืนตำแหน่งเดียวกับที่ `load` เลือก เรียงตาม `model.Item.order` ในแต่ละโฟลเดอร์ รวมเลขทศนิยม ยกเว้นเมื่อระบุลำดับใน `requests` ไม่อ่านไฟล์
- `at_paths(items, paths: [str], filter: Selection) -> Selection` เลือกตาม path ในโฟลเดอร์ของ collection (`""` คือทั้งหมด) ตามลำดับที่ให้มาและไม่ซ้ำ path ที่ไม่มีได้ `Unknown` · รายการว่างส่งต่อให้ `load` จะได้ทั้งหมด ผู้เรียกจึงต้องหยุดเองเมื่อไม่มีตัวที่ตรง
- `Suite.keep_tested()` เหลือเฉพาะตัวที่มี assertion ที่เปิดอยู่หรือเรียก `test(` ในสคริปต์ของตัวเอง
- `inspect(job: request.send.Job, move access: Access) -> Needs` รวมตัวแปรที่อ่านจากคำขอ การลงชื่อเข้าใช้ ใบรับรอง และการตรวจคำตอบ ใช้ `Needs.waits_for(n: Needs, earlier: Access) -> bool` ดูว่าต้องรอผู้เขียนค่าหรือไม่ OAuth 2 รอทุกตัวก่อนหน้า
- `Needs.lacking: Vec<model.contract.SecretKey>` บอกคีย์ที่ยังขาด ตัวรันเปิดแต่ละคีย์ครั้งเดียวต่อการรัน รวมทุกแถวและการส่งซ้ำ เก็บผลแยกตามโฟลเดอร์ ชื่อสภาพแวดล้อม และชื่อคีย์ ระหว่างรอคีย์ยังส่งคำขอที่ไม่ต้องรอค่านี้ได้ เมื่อหยุดจะปิดช่องตอบกลับและยกเลิกคีย์ที่ยังเข้าคิวอยู่ ส่งค่าผ่าน `Job.secrets` แล้วตรวจชื่อตัวแปรที่ซ้อนอยู่ข้างในอีกครั้ง ถ้าเปิดไม่ได้จะรอผู้เขียนตัวแปรก่อนหน้าแล้วรายงาน `MissingSecret` เฉพาะคำขอที่ใช้คีย์นั้น
- `Suite.job(s: Suite, index: u64, layers: Vec<model.contract.VarLayer>) -> request.send.Job` สร้างสำเนาครบสำหรับผู้เรียกที่ต้องใช้ทุกค่า ตัวรันปกติใช้ดัชนีร่วมทั้งรอบแล้วส่งเฉพาะค่าที่ต้องอ่าน
- `include` ต้องมีอย่างน้อยหนึ่ง tag ถ้าระบุ ส่วน `exclude` ตัดออกเสมอ นับ tag ของโฟลเดอร์แม่ด้วย
- แก้ `suite.entries[i].request` จากแท็บที่ยังไม่บันทึกได้ก่อนรัน ตั้ง `suite.workspace`, `send_cookies`, `store_cookies` ตามค่าของแอป
- `runner.batch.Options {}` เริ่มที่ `per_host: 16`, `rounds: 1`, `delay_ms: 0`, `bail: false`, `serial: false` ส่งพร้อมกันต่อ host ได้ 1–16 ตัว รวมไม่เกิน 96 ตัว
- `layers` รับ `Vec<model.contract.VarLayer>` รวมคำตอบ prompt ชื่อขึ้นต้นด้วย ? ส่วน `rows` รับ `Vec<Vec<model.Variable>>` หนึ่งแถวต่อรอบ
- จำนวนรอบใช้ค่ามากกว่าระหว่าง rounds กับจำนวนแถว ค่าในแถวใช้เฉพาะรอบนั้น ค่าที่ได้จากคำตอบอยู่ต่อ
- รันบนงานเบื้องหลัง ใช้ `std.tasks.PoolTasks`, `request.send.Sends.Live(hub)` และ `request.cookie.Cookies` ตัวเดียวกับ worker ของ hub
- ทุกครั้งที่ส่งใช้ `Job.snapshot` แยกกัน แถวที่ออกพร้อมแถวอื่นหรือแซงแถวก่อนหน้า (รวมแถวที่รอ Keychain) ต้องเทียบ cookie ทุก hop ณ เวลาที่ส่งกับ jar หลังรวมผลแถวก่อนหน้าตามลำดับ รวม cookie จาก redirect ของตัวเองด้วย ถ้าต่างกันให้ทิ้งผลแล้วส่ง GET, HEAD หรือ OPTIONS ซ้ำ การหมดอายุระหว่างรอรายงานอย่างเดียวไม่ทำให้ส่งซ้ำ และไม่นับเวลารอนี้ใน `Max-Age` บวกของคำตอบที่รอคิว
- การส่งซ้ำเพราะ cookie รอเฉพาะงานของ host เดียวกัน การลองซ้ำของตัวที่ไม่ผ่านรอทุกตัวที่ยังอยู่ระหว่างทาง รวม host อื่น เพราะสองชื่ออาจเป็นเซิร์ฟเวอร์เดียวกัน แถวที่อ่านตัวแปรยังรอผู้เขียน และแถวที่ต้องส่งเดี่ยวยังรอแถวก่อนหน้าทั้งหมด รายงานตามลำดับเสมอ เมื่อหยุดให้เก็บผลที่สิ้นสุดแล้วและทิ้ง cookie ของผลที่ต้องยกเลิก
- cookie ที่ยังไม่มีคำตอบไหนของการรันนี้ปล่อยไว้ตามเดิม ไปกับ request ได้ทีละตัว ดู[ตัวไหนรอตัวไหน](#ตัวไหนรอตัวไหน) · หลังได้ session ครั้งแรก ถ้าลองซ้ำแล้ว cookie ไม่เปลี่ยน ให้แถวที่ค้างส่งซ้ำพร้อมกันได้ ถ้าในช่วงที่ส่งซ้อนหรือลองใหม่ host เปลี่ยน cookie ที่ส่งไปด้วย ให้ค้างได้ครั้งละ 4 แถว ตั้งแต่ครั้งที่สองเหลือ 2 แถว ครบแปดครั้งให้ส่งทีละแถวตลอดการรันที่เหลือ การเปลี่ยนโดยตัวที่พาค่าใหม่ไปตัวเดียวก่อนไม่นับ คำตอบที่ไม่เปลี่ยนค่าไม่ล้างตัวนับ
- `runner.batch.Steps.Scripts(kit, rights)` เก็บตัวแปร ทำ assertion และรันสคริปต์ ดู [`runner.pipeline`](#runnerpipeline-สคริปต์ของ-request) · `Steps.Checks` เหมือนกันแต่ไม่รันสคริปต์
- `Access.checks_only: bool` คือตัวที่มีแต่ assertion กับตัวแปรจากคำตอบ ตัวรันตรวจให้บนงานที่รับข้อมูล layer ที่ต้องได้เรียก `Steps.after` ใช้ค่าเริ่มต้น `false`
- ระบุ `opaque` เมื่อไม่รู้ชื่อ เปลี่ยน cookie ส่งเอง หรือควบคุมลำดับ ใช้ `step.stop.requested()` ตรวจการยกเลิกในสคริปต์
- `Steps.after(job: request.send.Job, reply: Reply, step: Step) -> Review` ยืมคำตอบจริงผ่าน `reply.answer` รวมถึง URL, header, body และ trailer เช่นเดียวกับ `Steps.Checks` ที่ใช้ `script.check.reading`, `capture` และ `run` ก่อนปิดบังค่า
- `Reports.emit(.Result)` ได้คำตอบที่ปิดบังค่าแล้ว รวมข้อความของ assertion, test, reason และชื่อคำขอถัดไป `Summary.issues` กับ `Summary.problems` ปิดบังค่าเช่นกัน ส่วน `Summary.layers` และ `Summary.changes` เก็บค่าจริงจากคำตอบและสคริปต์เพื่อใช้ต่อ ห้ามส่งสองฟิลด์นี้เข้า log หรือรายงาน โดย changes เก็บการแก้ไขล่าสุดต่อระดับและชื่อทุกระดับ รวมการลบ ค่าลับยังเป็น `Sensitive.Unsaved`
- `script.check.review(input: Inspection, fill: |move str| -> Filled, hide: |str| -> str) -> Vec<model.contract.AssertionResult>` รับ `Inspection { rows, known, stop }` ที่ยืมรายการ assertion, คำตอบจริงกับตัวแปร และสัญญาณหยุด ใช้ `fill` เติมตัวแปรก่อนเปรียบเทียบและ `hide` ปิดค่าลับเมื่อทำข้อความแสดงผล
- ข้อความ assertion ปิดค่าลับก่อนตัดที่ 200 ไบต์ รวมค่าลับที่อยู่ใน JSON, form หรือ query ของตัวแปรที่เก็บจากคำตอบ เมื่อหยุดระหว่างปิดบัง body ให้ดูข้อความใน `reason` กับ body ที่ได้แทนข้อมูลส่วนที่อ่านไม่ครบ ขนาดใช้ `Response.wire_size` เสมอเมื่อมีค่านี้
- ให้ layer ของ `runner.batch.Reports` รับ `emit(move event: runner.batch.Event)` แล้วส่งต่อทันที การรอใน layer นี้จะถ่วงการยกเลิก
- `run(suite: runner.plan.Suite, options: Options, stop: Stop) -> Summary` เติมช่องว่างทันทีเมื่อมีงานที่พร้อม เก็บคำตอบที่รอรายงานได้ 96 ตัว เมื่อขนาด body ที่รอรวมกับค่าประมาณของตัวที่กำลังส่ง (ใช้ขนาดล่าสุด) ถึง 256 MB งดเริ่มงานเพิ่มจนกว่าจะรายงานได้
- GET, HEAD และ OPTIONS ที่ส่งซ้อนกันแล้วไม่ผ่านจะลองเดี่ยวอีกครั้งเมื่อไม่มีตัวอื่นอยู่ระหว่างทาง รวม 429 กับ 5xx ยกเว้นมีการตรวจและผ่านทุกข้อ ถ้าครั้งแรกได้คำตอบแต่ครั้งที่สองถูกปฏิเสธ (สถานะ 400 ขึ้นไปหรือไม่มีคำตอบ) ใช้คำตอบแรก เพราะเป็นตัวที่ส่งได้ครั้งเดียว ตัวที่พาตัวแปรไปและตั้งค่าใหม่ให้ตัวแปรเดียวกัน (token ที่เปลี่ยนทุกคำตอบ) ไม่ลองซ้ำเมื่อเซิร์ฟเวอร์รับแล้ว
- ผลที่ล้มเพราะ proxy (`FailureKind.Proxy`) ไม่ถูกส่งซ้ำเองไม่ว่าเพราะอะไร รวมกรณี cookie เปลี่ยน เพราะรหัส proxy ที่ผิดนับทุกครั้งและอาจทำให้บัญชีถูกล็อก
- `State` บอกช่วงของการรัน `Waiting` บอกสาเหตุ `Running` แจ้งทุกครั้งที่ส่ง รวมครั้งที่ลองใหม่ `at` มี request id, round และ index เริ่มที่ 0
- `Waiting { at: Place, why: Wait, variable: str, waits_for: Option<u64>, because: runner.plan.Why, by: u64 }` มีชื่อใน `variable` เมื่อรอค่า และตำแหน่ง request ที่รอใน `waits_for` โดย `why` ยังใช้ `Variable(model.Id)` หรือ `Barrier` ได้เหมือนเดิม ส่วน `because` กับ `by` บอกเหตุตาม[ตารางข้างล่าง](#ตัวไหนรอตัวไหน) ตัวที่ส่งเดี่ยวแจ้งเฉพาะ 96 ตัวถัดไป ตัวที่ทำให้ที่เหลือไปทีละตัวแจ้งทุกตัว และเมื่อทั้งรอบไปทีละตัว เหตุมากับ `Queue` ตอนเริ่มรอบ
- `Result` มี `next_request_name: str` (ว่างเมื่อไม่ได้สั่งข้ามไปชื่ออื่น) กับ `should_stop_runner_execution: bool` และส่ง `model.contract.SendResult` ตามลำดับพร้อม `reason` เมื่อข้าม ผู้รับเป็นเจ้าของ body เลือกเก็บหรือทิ้งได้
- เรียก `stop.cancel()` จากอีกงาน ใช้ Stop ใหม่ทุกรอบที่กด Run รอ `run` คืนค่าก่อน `release` ไม่ต้องหยุด hub ที่แท็บอื่นใช้
- `Summary` มี passed, failed, errors, skipped, tests, assertions, elapsed_ns, overlap_percent, retried, resent, serial, stopped, problems, layers และ changes
- `tests_passed` และ `tests_failed` นับผลเทสต์ แยก `script_errors` จาก `tests` และแยก `cancelled` จาก `errors` คำตอบที่ต้องทิ้งแต่กดหยุดก่อนส่งซ้ำจะเป็น `Failed(Cancelled)` ตัวที่ยังไม่ได้ส่งเป็น `Skipped`
- `issues: Vec<Problem>` เก็บ `at: Place` และ `message: str` ทุกปัญหา ส่วน `problems: Vec<str>` เป็นข้อความเดิมสำหรับหน้ารัน
- `overlap_percent` นับช่วงที่ worker ทำงานจริงของครั้งที่นำมารายงาน หารด้วยจำนวนที่ผ่าน ไม่ผ่าน หรือเกิดข้อผิดพลาด ไม่รวมตัวที่ยกเลิกหรือข้าม
- เก็บ `summary.alone` ใส่ `options.alone` ครั้งหน้าเมื่อ id ยังตรงกัน ถ้าเปิดใหม่ให้จับคู่ id กับ path ก่อนบันทึก

### ตัวไหนรอตัวไหน

การรันพร้อมกันให้ผลเท่ากับการรันทีละตัว: เซิร์ฟเวอร์ได้ request ชุดเดียวกันด้วยค่าเดียวกัน ตัวที่เขียนข้อมูลไปตามลำดับเดิม ผลเทสต์ ตัวแปร cookie รายงาน และเลขจบก็เท่ากัน ที่เกินมาได้มีแต่ GET, HEAD และ OPTIONS ที่ส่งซ้ำ นับอยู่ใน `resent` กับ `retried` เมื่อไม่แน่ใจให้รอ

GET, HEAD และ OPTIONS ไปพร้อมกันได้ถ้าไม่เข้าแถวไหนในตาราง ช่อง "ตัวหลัง" บอกว่าตัวที่อยู่ถัดไปต้องรอให้ตัวนี้จบก่อนหรือไม่

| `runner.plan.Why` | request แบบไหน | รอใคร | ตัวหลัง |
|---|---|---|---|
| `Variable` | ใช้ตัวแปรที่ตัวก่อนหน้าอาจตั้ง จากตัวแปรหลังคำตอบหรือสคริปต์ทุกระดับ นับที่อยู่ในค่าของตัวแปรอื่น การลงชื่อเข้าใช้ ใบรับรอง และ assertion ด้วย | ตัวล่าสุดที่ตั้งตัวแปรนั้น | ไม่รอ |
| `Both` | ใช้และตั้งตัวแปรเดียวกัน เช่น token ที่เปลี่ยนทุกคำตอบ | ทุกตัวก่อนหน้า | ไม่รอ เว้นแต่ใช้ตัวแปรนั้น |
| `Unclear` | ใช้ชื่อตัวแปรที่ประกอบขึ้นเอง | ทุกตัวก่อนหน้า | ไม่รอ |
| `Writes` | method อื่นที่ไม่ใช่ GET, HEAD, OPTIONS | ทุกตัวก่อนหน้า | รอ |
| `Label` | `parallel: no` ที่ request หรือโฟลเดอร์ | ทุกตัวก่อนหน้า | รอ |
| `Token` | ลงชื่อเข้าใช้ด้วย OAuth 2.0 เพราะ token ใหม่อาจทำให้ตัวเก่าหมดอายุ | ทุกตัวก่อนหน้า | รอ |
| `Pause` | สคริปต์ปล่อยให้เวลาผ่าน (`bru.sleep`, `setTimeout`, `setInterval`) เช่น รอให้งานในเซิร์ฟเวอร์เสร็จ | ทุกตัวก่อนหน้า | รอ |
| `Cookie` | พา cookie ที่ยังไม่มีคำตอบไหนของการรันนี้ปล่อยไว้ตามเดิม เพราะเซิร์ฟเวอร์อาจปิด session เมื่อเห็นค่าเก่าซ้ำ | ทุกตัวก่อนหน้า | รอ แล้วไปพร้อมกันได้เมื่อคำตอบไม่เปลี่ยน cookie |
| `Cookie` | ออกไปแล้ว แต่คำตอบก่อนหน้าเปลี่ยน cookie ที่ควรพาไป | คำตอบนั้น แล้วส่ง GET, HEAD, OPTIONS ใหม่ | ไม่รอ |
| `Flaky` | ไม่ผ่านตอนส่งพร้อมตัวอื่น หรืออยู่ใน `options.alone` | ทุกตัวก่อนหน้า | รอ |
| `Script` | สคริปต์ที่สั่งข้าม หยุด ส่งหรือเรียก request อื่น แตะ cookie หรือบอกก่อนไม่ได้ว่าตั้งตัวแปรไหน | ทุกตัวก่อนหน้า | ทีละตัวจนจบการรัน |
| `Clock` | สคริปต์หรือ assertion ดูเวลาตอบ | ทุกตัวก่อนหน้า | ทีละตัวจนจบการรัน |
| `Bail`, `Delay`, `Serial` | ตั้ง `bail`, `delay_ms` หรือ `serial` | ทุกตัวก่อนหน้า | ทีละตัวทั้งการรัน |

- `parallel: yes` ยกเลิกแถว `Writes` กับ `Pause` เพราะผู้ใช้บอกเองว่าไปพร้อมกันได้ ตัวแปร cookie และแถวอื่นยังรอตามเดิม · ตัวที่เขียนข้อมูลไม่ถูกส่งซ้ำ ถ้ามันออกไปก่อนที่คำตอบก่อนหน้าจะเปลี่ยน cookie ที่ควรพาไป `Summary.issues` บอกให้เอาป้ายออก
- สคริปต์ไม่มีคำสั่งอ่านหรือเขียนไฟล์ จึงไม่มีไฟล์ให้รอ
- `runner.batch.outlook(suite: runner.plan.Suite, options: Options) -> Vec<runner.plan.Hold> needs { Steps }` บอกก่อนรันว่าแต่ละตัวรอใครเพราะอะไร `Hold { after: Option<u64>, why: Why, by: u64, variable: str }` · `after` คือตำแหน่งตัวสุดท้ายที่ต้องจบก่อน · `by` คือตัวที่เป็นเหตุ ซึ่งอาจเป็นตัวที่รอเอง · ไม่บอกการรอที่จะไม่เกิด แต่ cookie, ค่าลับ และชื่อที่ได้จากคำตอบหรือสคริปต์รู้ได้ตอนรันเท่านั้น จึงมากับ `Event.Waiting`
- `runner.plan.Why.text(w: Why, who: str, variable: str) -> str` เป็นประโยคสั้นสำหรับหน้ารันและ `--verbose` · `who` คือชื่อของตัวที่ `by` หรือว่างเมื่อเป็นตัวที่รอเอง
- `runner.plan.outlook(suite, terms: Terms, touches: |request.send.Job| -> Access) -> Vec<Hold>` คือตัวเดียวกันสำหรับผู้เรียกที่บอกเองว่าสคริปต์แตะอะไร

## `runner.pipeline` สคริปต์ของ request

```blood
let kit = runner.pipeline.Kit.new()?                              // ชุดเดียวทั้งแอป
let searches = fork { kit.serve() }                               // จนกว่าจะ kit.stop()

let v = runner.pipeline.Visit { path: "auth/login.api", stop, time: runner.pipeline.now() }
let p = runner.pipeline.before(kit, mut job, v)                   // pre_request ทุกระดับ แล้วแก้ job ตามนั้น
let result = if p.refused is .Some(why) { model.contract.SendResult { request: id, outcome: why.clone() } }
    else { request.send.collect(id, request.send.Sends.send(move job)) }
let review = runner.pipeline.after(kit, move p, mut result, v)    // ตัวแปรจากคำตอบ, post_response, assertion, tests
```

- `Kit.new() -> Kit needs { std.sys.Random } fails { script.engine.Failure }` ใช้พร้อมกันได้จากทุก thread ผ่าน view ปิดด้วย `stop()` รอ `serve` จบ แล้ว `release()`
- `before(kit: Kit, mut job: request.send.Job, v: Visit) -> Passage` และ `after(kit: Kit, move p: Passage, mut result: model.contract.SendResult, v: Visit) -> runner.batch.Review` ใช้ `std.tasks.Tasks` รันบนงานเบื้องหลัง ถือ `Passage` ข้ามการส่งโดยไม่ต้องเปิดดู
- `Visit` มี `path` ของไฟล์ `.api` นับจากโฟลเดอร์ collection, `stop: view std.sync.Atomic<bool>` ที่ยกจาก thread ไหนก็ได้ (สคริปต์จบใน 50 ms), `time` จาก `now()`, `mode`, `trusted`, `iteration`, `iterations` และ `veil` ซึ่งรู้ค่าลับที่ได้ระหว่างส่ง เช่น token ของ OAuth 2 การส่งทีละตัวขอจาก `Sends.veil(id)` แล้วใส่ก่อน `after` และใช้ตัวเดิมต่อกับ `Keepsake.covered` ได้
- `Passage.refused: Option<model.contract.Outcome>` มีค่าเมื่อห้ามส่ง: `.Skipped` จาก `skipRequest` (หรือ `stopExecution` ในการรันทั้งชุด ยกเว้นคำขอที่ `bru.runRequest` เรียก), `.Failed(.InvalidRequest)` เมื่อสคริปต์พังหรือตั้งค่าที่ส่งไม่ได้, `.Failed(.Cancelled)` เมื่อถูกหยุด เรียก `after` ต่อเสมอ ผลเทสต์กับข้อความที่ได้ก่อนนั้นจะอยู่ครบ
- `Review.outcome.changes` คือตัวแปรที่คำตอบและสคริปต์เปลี่ยน ทุกระดับ ตามลำดับ ใส่ใน job ถัดไปด้วย `runner.batch.take_in(mut job, changes)` · `tests` รวมแถวของสคริปต์ที่พัง · `printed` และ `error` พร้อมแสดง · `next` กับ `stop` มีผลเฉพาะตอนรันทั้งชุด · `Review.problems` บอกสคริปต์ที่ไม่ได้รัน เช่น JavaScript ที่ยังไม่ได้แปลง · `Review.replaced` คือ body ที่สคริปต์วางแทนของจริง มีเฉพาะเมื่อสคริปต์เปลี่ยน
- `runner.batch.unseal(mut job, keys, stop)` อ่านค่าลับที่ `wanted` บอกจาก Keychain ลงใน job ก่อนเรียก `before` ใช้บนงานเบื้องหลังเพราะ Keychain อาจถามรหัสผู้ใช้
- `res.setBody` เปลี่ยน body ใน `result` ให้แสดง body นั้นแทน โดยปิดค่าลับแล้ว ส่วนคำตอบที่สคริปต์ไม่ได้แก้คืนตามที่ได้มา
- `refused` เป็น `.InvalidRequest` ด้วยเมื่อสคริปต์ประกอบชื่อ `{{?คำถาม}}` ที่ยังไม่มีคำตอบ และเป็น `.Cancelled` เมื่อถูกหยุดไปแล้ว แม้ request นั้นมีแค่ `tests` หรือไม่มีสคริปต์เลย
- `conclude(kit, move p, mut result, v) -> Ending` คือ `after` ที่บอกเพิ่มสิ่งที่การรันทั้งชุดต้องรู้ แท็บที่ส่งทีละตัวใช้ `after` ก็พอ
- `req.setUrl` เก็บพารามิเตอร์ในตารางที่ไม่ได้แตะไว้เป็นแถวเดิม จึงเข้ารหัสเหมือนเดิม ส่วนที่เพิ่มหรือแก้ถูกตัดที่ `&` เป็นแถวใหม่ และค่าของตัวแปรในแถวใหม่เป็นค่าเดียวเสมอ ถ้าข้อความเดียวกันอ่านได้หลายแบบ แถวคงลำดับเดิม · `#` ที่อยู่ในแถวเดิมเป็นส่วนของค่า ที่สคริปต์เพิ่มเองเริ่ม fragment ซึ่งไม่ถูกส่ง · `req.setBody('')` ล้าง multipart และไฟล์ด้วย
- `wanted(kit: Kit, job: request.send.Job, v: Visit) -> Vec<model.contract.SecretKey>` คือค่าลับที่สคริปต์อ่านแต่ job ยังไม่มี ให้เปิดใส่ `job.secrets` ก่อน `before` คืนว่างเมื่อไม่ได้เชื่อถือ collection · ไม่รวมชื่อที่สคริปต์ประกอบเองใน `{{…}}` ผู้ส่งเปิดให้ตอนส่ง แต่ถ้าสคริปต์อ่านค่านั้นเองจะได้ error ที่บอกให้เขียนชื่อเต็มไว้ในไฟล์
- `access(kit: Kit, job: request.send.Job) -> runner.plan.Access` อ่านจากตัวสคริปต์ว่าแตะตัวแปรชื่อไหน ชื่อที่คำนวณ, `bru` ที่ถูกส่งต่อ, การควบคุมลำดับ และการเปลี่ยน method เป็นตัวที่ไม่ใช่ GET, HEAD, OPTIONS ได้ `opaque` เมื่อไม่แน่ใจก็ `opaque`
- ไฟล์หนึ่งใช้ VM ใหม่ต่อหนึ่งช่วง โค้ดนอกฟังก์ชันรันทุกช่วงที่ไฟล์นั้นมีฟังก์ชัน ตัวแปรชื่อ `tests` ที่เป็นข้อความ ตัวเลข หรือตารางไม่นับเป็นช่วง พังระดับไหนหยุดระดับที่เหลือของช่วงนั้น แต่ `post_response` ที่พังไม่หยุด assertion และ `tests`
- สคริปต์ที่รันพร้อมกันใช้หน่วยความจำรวมไม่เกิน 448 MB และเข้าคิวตามขนาดที่คาดไว้ ไฟล์ที่ชนเพดานรวมทั้งที่ยังไม่ได้ทำอะไรนอก VM จะรอจนไม่มีสคริปต์อื่น แล้วรันใหม่หนึ่งครั้งพร้อมหน่วยความจำทั้งหมด ไฟล์ที่พิมพ์ บันทึกผลเทสต์ หรือแก้ตัวแปร request หรือคำตอบไปแล้วรันซ้ำไม่ได้ จึงพังด้วยข้อความ `scripts running together exceeded the memory limit they share`
- เพิ่มโมดูลใหม่ที่ `modules()` ใน `kit.blood` และวาง layer ใน `start` ของ `play.blood` ชื่อที่ต้องรันเดี่ยวเพิ่มใน `touched.blood`

### สิ่งที่ถูกซ่อน และสิ่งที่สคริปต์ทำไม่ได้เมื่อยังไม่เชื่อถือ

- ค่าลับขึ้นเป็น `<hidden>` เมื่ออยู่ครบทั้งค่า ทั้งแบบตรง ๆ, percent-encoded, ใน JSON และใน Base64 รวมตอนที่ข้อความถูกตัดกลางค่านั้น body ที่ไม่ใช่ UTF-8 ถูกค้นหลังถอดรหัสตัวอักษร และเป็น UTF-8 ในผลเมื่อมีอะไรถูกปิด ใช้กับข้อความที่พิมพ์ ชื่อเทสต์ error, assertion, ปัญหา และชื่อใน `setNextRequest` ค่าใหม่ที่สคริปต์ตั้งให้ตัวแปรลับถูกซ่อนทันทีโดยไม่ต้องอ่านกลับก่อน
- สิ่งที่สคริปต์ทำขึ้นจากค่าลับแบบอื่น เช่น กลับตัวอักษร แบ่งครึ่ง หรือ hash จำไม่ได้ จึงไม่ถูกซ่อน และถ้าสคริปต์เก็บไว้ก็เป็นตัวแปรธรรมดา
- ตอนรันทั้งชุด ซ่อนค่าลับที่ request นั้นใช้ หรือที่สคริปต์ของมันอ่านหรือเขียน ถ้าคำตอบมีค่าของตัวแปรลับตัวอื่น หรือค่าเก่าที่สคริปต์ของ request ก่อนหน้าเปลี่ยนไปแล้ว ค่านั้นขึ้นตามจริง เหมือนกันทั้งรันพร้อมกันและทีละตัว
- เมื่อ `trusted: false` สคริปต์ได้คำตอบที่ปิดค่าลับแล้ว ทุกที่ที่มันอ่านได้: body, header, ข้อความสถานะ, URL และสิ่งที่ส่งไป JSON ยังเป็น JSON แม้ค่าลับเป็นเครื่องหมายของมัน เช่น `"` · header `Cookie` กับ `Set-Cookie` เป็น `<hidden>` ทั้งบรรทัด ส่วนที่อื่นปิดเฉพาะ cookie ที่ยาวตั้งแต่ 8 ตัว หรือตั้งแต่ 6 ตัวถ้าเป็นตัวอักษรปนตัวเลข เพราะ `lang=th` จะพาคำธรรมดาหายไปด้วย
- `req` ใน assertion และตัวแปรจากคำตอบคือสิ่งที่ส่งออกไปแล้ว โดยค่าลับเป็น `<hidden>` คำขอที่ไม่มีสคริปต์ใช้ `asked_of(job, timeline, mode)`
- ตัวแปรจากคำตอบ (`vars:post-response`) และ assertion เป็นของผู้ใช้เอง จึงอ่านคำตอบจริงเสมอ ตัวแปรที่ได้ค่าลับไปเป็นตัวแปรลับ รวมค่าลับใน Base64 ไม่ว่าส่งทีละตัวหรือรันทั้งชุด และไม่ว่าเชื่อถือหรือไม่ · เมื่อ `trusted: false` สคริปต์เห็นตัวแปรนั้นเป็น `<hidden>` ใน request นั้น และอ่านไม่ได้ใน request ต่อไป ส่วน `{{ตัวแปร}}`, `{{ตัวแปร.id}}` และ assertion ใช้ได้ตามปกติ · `bru.getAssertionResults()` บอกเฉพาะผลที่ได้จากสิ่งที่สคริปต์เห็นเอง
- สิ่งที่สคริปต์ตั้งจากส่วนที่ถูกปิดไม่ถูกเก็บ ค่าเดิมจึงไม่ถูกทับด้วย `<hidden>` ส่วนคำว่า `<hidden>` ที่สคริปต์เขียนหรือต่อขึ้นเอง หรือคัดลอกจากตัวแปรธรรมดา ถูกเก็บ: เมื่อมีตัวแปรที่ได้คำนี้ไป สคริปต์รันอีกรอบโดยใช้คำอื่นแทนเฉพาะส่วนที่ถูกปิด ค่าที่เหมือนกันทั้งสองรอบไม่ได้มาจากส่วนนั้น · ใน request ที่ส่งไปทุก `<hidden>` นับเป็นส่วนที่ถูกปิด เพราะ timeline ไม่มีข้อความเดิม · `Review.problems` มี `runner.pipeline.BLIND` ต่อด้วยชื่อตัวแปร และมีข้อความเดียวกันเมื่อเทสต์หลังได้คำตอบไม่ผ่าน หน้าต่างใช้ข้อความนี้ตัดสินว่าจะเสนอปุ่ม "เชื่อถือ" หรือไม่
- เมื่อ `trusted: true` สคริปต์ได้คำตอบตามที่มา
- แอปรู้จักเฉพาะค่าลับที่ request นั้นใช้ ตัวอื่นไม่ได้ถูกเปิดจาก Keychain ถ้าเซิร์ฟเวอร์ส่งมันมาเอง สคริปต์เห็นตามจริง ค่าลับที่เซิร์ฟเวอร์แปลงเป็น hex หรือ HTML entity กับค่าลับยาวหนึ่งหรือสองตัวที่อยู่กลางข้อความ Base64 ก็เช่นกัน · การปิดดูจากค่า สคริปต์จึงรู้ได้ว่าคำที่มันใส่ใน request เองตรงกับค่าลับหรือไม่ รหัสสั้นที่ไล่เดาได้ เช่น PIN ยังรั่วทางนี้
- เมื่อ `trusted: false` สิ่งที่ `pre_request` เขียน (ตัวแปร, URL, method, header, body) ห้ามพาค่าลับที่ request เดิมไม่มีเข้ามา ไม่ว่าตรง ๆ หรือผ่านตัวแปรอื่น และถ้า request มีค่าลับ ห้ามเปลี่ยน scheme, host หรือ port ที่มันไป รวมที่อยู่ของ OAuth 2 และ proxy ถ้าผิด request ไม่ออก `refused` เป็น `.InvalidRequest` ที่ขึ้นต้นด้วย `untrusted secret access` และตัวแปรที่ตั้งในช่วงนั้นถูกทิ้ง
- ตัวแปรอยู่นานกว่า request ที่ตั้งมัน สคริปต์ที่ยังไม่เชื่อถือจึงตั้งตัวแปรที่พาไปหาค่าลับไม่ได้เลยทุกช่วง แม้ request นั้นมีค่าลับตัวนั้นอยู่แล้ว หรือตอนนี้มีตัวแปรอื่นบังค่าลับไว้
- ในการรันทั้งชุด กฎเรื่องปลายทางและค่าลับที่เพิ่มเข้ามาใช้กับตัวแปรที่สคริปต์ของ request ก่อนหน้าแก้หรือลบด้วย ส่วนตัวแปรที่ collection ดึงจากคำตอบเอง (`vars:post-response`) ใช้ได้ตามปกติ
- ทุกตัวใน `Review.outcome.changes` ที่สคริปต์ตั้งเมื่อ `trusted: false` มี `suspect: true` ตัวที่ collection ดึงจากคำตอบเองไม่มี ผู้เรียกที่ส่งทีละตัวเก็บเครื่องหมายนี้ไว้กับตัวแปร ไม่เขียนตัวแปรนั้นลงไฟล์ และก่อนส่ง request ถัดไปถาม `runner.pipeline.astray(job, own)` โดย `own` คือ `job` ที่ไม่มีตัวแปรเหล่านั้น ถ้าได้คำตอบ request ต้องไม่ออก หน้าต่างทำตามนี้
- การรันทั้งชุดรับตัวแปรที่สคริปต์ซึ่งยังไม่เชื่อถือตั้งไว้ก่อนหน้าทาง `runner.batch.Options.suspects` แยกจาก `layers` ค่าเหล่านี้ใช้ได้ในการรัน แต่นับเหมือนสคริปต์ในการรันนั้นเป็นคนตั้ง request ที่ค่าลับจะไปที่ใหม่เพราะมันจึงไม่ออก ด้วยข้อความเดียวกัน ตัวอื่นออกตามปกติ `Summary.changes` ไม่ส่งค่าเริ่มต้นนี้กลับ และค่าที่สคริปต์ตั้งระหว่างรันมี `suspect: true` เช่นกัน CLI เริ่มโดยไม่มีค่าเหล่านี้
- **ยังไม่ครอบคลุม**: เมื่อสคริปต์ที่ยังไม่เชื่อถือลบตัวแปร Runtime ที่ไม่ได้มาจากมัน หน้าต่างไม่จำการลบนั้น ค่าชื่อเดียวกันในชั้นล่างที่กลับมาใช้จึงนับเป็นของผู้ใช้
- `bru.interpolate` ปฏิเสธค่าลับของ collection ที่ยังไม่เชื่อถือก่อนเติมข้อความ คำปฏิเสธจึงไม่บอกความยาว

### สิ่งที่สคริปต์ส่ง เรียก และคุกกี้

```blood
pub shareable service runner.pipeline.Outside default Outside.Nothing { deliver, unseal, find, cookies, keep, zone }
pub layer runner.pipeline.Outside.Live: Outside
    needs { model.contract.ScriptCrypto, request.send.Sends, request.cookie.Cookies, model.contract.Files, std.sys.Clock, std.tasks.Tasks }
pub fn runner.pipeline.Passage.exchanges(p: Passage) -> Vec<model.contract.Exchange>
pub fn runner.plan.find(root: str, path: str) -> Option<Found> needs { model.contract.Files }
```

- `before`, `after`, `conclude` และ `runner.batch.run` ต้องมี `Outside` ใช้ `Outside.Live` ในแอปและ CLI ส่วน `Outside.Nothing` คือที่ที่สคริปต์ส่งอะไรไม่ได้และเวลาเป็น UTC
- ใช้ได้เมื่อ `trusted: true` เท่านั้น ถ้าไม่เชื่อถือ ทุกคำสั่งเป็น error ที่มีคำว่า `script.api.net.UNTRUSTED` และบอกวิธีอนุญาต ไม่มีอะไรถูกส่ง
- ทุกครั้งที่ส่งอยู่ใน `result.timeline` ด้วย `Cause.Script` ปิดค่าลับแบบเดียวกับการส่งอื่น ของ `pre_request` อยู่ก่อนของ request เอง ถ้า `before` ห้ามส่ง ใช้ `Passage.exchanges` กับ timeline ของตัวเอง หรือเรียก `after` ซึ่งใส่ให้ครบ
- request หนึ่งรวมตัวที่มันเรียก ส่งได้ 100 ครั้ง รอเซิร์ฟเวอร์รวมได้ 10 นาที (`MOST` และ `PATIENCE` ใน `desk.blood`) อ่านและส่ง body ได้ครั้งละ 16 MB รวมไฟล์ทุกไฟล์ในนั้น และซ้อนกันได้ `script.engine.MAX_INSIDE` ชั้น เวลาที่รอไม่นับเป็นขั้นตอนของสคริปต์
- `stop` หยุดได้ทั้งตอนรอชื่อ รอ handshake และรอ body
- `runRequest` อ่านไฟล์ที่บันทึกแล้วใหม่ทุกครั้ง รันสคริปต์ของตัวนั้นทุกระดับด้วยกติกาเดียวกัน ตัวแปรระดับ Runtime, Environment, Global และ Collection ที่มันตั้งส่งต่อให้ตัวที่เรียก ส่วนของโฟลเดอร์และของ request ไม่ส่งต่อ
- ชื่อเหล่านี้ทำให้ `access` ตอบ `opaque` ตัวรันจึงส่งตัวนั้นเดี่ยวและไม่ส่งซ้ำ
- คุกกี้มาจาก `job.snapshot` ถ้ามี ไม่อย่างนั้นมาจาก jar ของแอป และตรวจแบบเดียวกับ `Set-Cookie` ของคำตอบ
- `Outside.zone(ms)` บอกว่านาฬิกาของเครื่องเร็วกว่า UTC กี่วินาทีในเวลานั้น รวมเวลาออมแสง ถูกถามเมื่อสคริปต์ใช้เวลาท้องถิ่นเท่านั้น

### ตอนรันทั้งชุด

```blood
provide { request.send.Sends.Live(hub), runner.batch.Steps.Scripts(kit, .{ time: runner.pipeline.now() }), Log(board) } {
    runner.batch.run(suite, options, stop)
}
```

- `runner.batch.Rights { time, mode: .Runner, trusted: false }` · CLI ใช้ `mode: .CommandLine` · `trusted` คือผู้ใช้ยอมให้สคริปต์ของ collection นี้อ่านค่าลับ
- สคริปต์รันบน thread ที่รอคำตอบของ request นั้น ตัวที่ส่งพร้อมกันจึงรันสคริปต์พร้อมกัน `Steps.lend` คือทางที่ layer ให้ยืม `Tools` layer อื่นไม่ต้องเขียน · `Running` แจ้งก่อน `pre_request`
- ใครรอใครอยู่ใน[ตารางนี้](#ตัวไหนรอตัวไหน)
- ชื่อที่สคริปต์ประกอบเองใน `{{…}}` ไม่เห็นจากตัวไฟล์ หลัง `pre_request` ตัวรันจึงเทียบชื่อที่สคริปต์เขียนลงใน request และตัวแปรกับชื่อที่รู้ล่วงหน้า ถ้ามีชื่อใหม่ request ยังไม่ออก ผลรอบนั้นถูกทิ้ง และสคริปต์รันใหม่ตั้งแต่ต้นหลังทุกตัวก่อนหน้าจบ โดยไม่นับใน `retried` · ตัวที่อ่านและเขียนชื่อเดียวกันได้ตัวแปรทุกตัวตั้งแต่แรก ชื่อที่ประกอบเองจึงมีค่าในทุกช่วง
- ตัวแปรเป็นค่าลับหรือไม่ ตัดสินตามลำดับของ request ตอนเก็บผล จึงได้เหมือนกันทั้งรันพร้อมกันและทีละตัว
- ค่าลับที่เครื่องนี้ไม่มี ไม่ทำให้ request ที่มีสคริปต์พังก่อนสคริปต์รัน เพราะ `pre_request` อาจตั้งค่าให้ ถ้าไม่ตั้ง ผู้ส่งจะแจ้งเอง
- **แถวที่ถูกส่งซ้ำเริ่มใหม่ทั้งหมด**: job ใหม่ แล้วรัน `pre_request` และทุกช่วงอีกครั้ง ตัวแปร ผลเทสต์ ข้อความที่พิมพ์ และ cookie ของรอบแรกถูกทิ้ง มีแค่เซิร์ฟเวอร์ที่เห็นสองครั้ง ส่งซ้ำได้หรือไม่ดูจาก method ที่สคริปต์ตั้งไว้ ตัวที่ส่งเดี่ยวหรือถูกสคริปต์ห้ามส่งไม่ส่งซ้ำ
- `Event.Result.printed: Vec<str>` คือสิ่งที่สคริปต์ของแถวนั้นพิมพ์ ปิดค่าลับแล้ว
- `runner.plan.Needs.optional` คือค่าลับที่มีแต่สคริปต์เอ่ยชื่อ ตัวรันเปิดให้ครั้งเดียวต่อการรัน ถ้าไม่มี request ยังส่งได้

### ราคา

Apple M4, release, 2026-12-31 · `QUEUE_WAIT=600 tools/queue.sh alone tools/blood.sh test --release --show-output --tag slow pkg/runner/pipeline/cost_tests.blood` · เวลาของ `before` รวม `after` ไม่รวมการส่ง ค่ากลางของ 21 รอบ รอบละ 200 ครั้ง

| งาน | เวลา |
|---|---:|
| ไม่มีสคริปต์ | 0.2 µs |
| ฟังก์ชันว่างหนึ่งช่วง | 14.5 µs |
| ฟังก์ชันว่างหนึ่งช่วง ในไฟล์ที่มี `require("js")` | 21.1 µs |
| `test` เดียว ตรวจห้าข้อ | 42.6 µs |
| เหมือนข้อบน ใน request ที่มีค่าลับและยังไม่เชื่อถือ collection | 44.5 µs |
| `test` เดียว ตรวจห้าข้อ และอีก `test` ที่ใช้ `Nil()` | 95.3 µs |
| `pre_request` สามระดับ ระดับละ `setHeader`, `getEnvVar`, `setVar` | 94.8 µs |
| เหมือนข้อบน ใน request ที่มีค่าลับและยังไม่เชื่อถือ collection | 100 µs |

- รันทั้งชุด GET 1,000 ตัว เซิร์ฟเวอร์ตอบใน 20 ms ตัวละหนึ่ง `test` ห้าข้อ ใช้ 1424 ms ไม่มีสคริปต์ใช้ 1398 ms ถ้าเซิร์ฟเวอร์ตอบทันทีใช้ 26.6 กับ 24.3 ms สคริปต์ที่ประกอบ URL เองใช้ 1397 ms เพราะยังส่งพร้อมกันได้ ดู [V7](batch/v7.md#scripts-2026-12-30)
- `Kit.new` ใช้ 3.0 ms ครั้งเดียว
- ช่วงที่ไฟล์ไม่มีฟังก์ชันไม่ถูกรัน ดูจากข้อความของไฟล์ ถ้าไฟล์ใช้ `_G` แบบที่บอกชื่อไม่ได้ (`_G[name]`, `rawset(_G, name, f)`, `local g = _G`, `setmetatable(_G, …)`) รันครบทั้งสามช่วง คำสั่งนอกฟังก์ชันจึงทำงานทุกช่วง และช่วงที่เกินมามีราคาเท่าฟังก์ชันว่างในแม่แบบใหญ่ ไฟล์อื่นไม่เสียอะไรเพิ่ม VM ไม่มี `setfenv`, `getfenv`, `load` จึงไม่มีทางอื่นไปถึง global
- แม่แบบของ VM มีสองตัว ไฟล์ที่เรียก `require` ใช้ตัวใหญ่เพื่อให้ไลบรารีเข้าถึง `jsHost` ได้ คำนี้ในคอมเมนต์หรือในข้อความไม่นับ

| แม่แบบ | เวลาสร้าง | หน่วยความจำ | เวลาเพิ่มต่อหนึ่งช่วง |
|---|---:|---:|---:|
| ปกติ | 0.34 ms | 73 KiB | – |
| มี `js` | 0.57 ms | 72–87 KiB | 6.6 µs |

- `Nil()`, `a("table")` และการเทียบที่ซับซ้อนโหลดส่วนที่สองของ `script.expect` เพิ่มราว 45 µs ต่อหนึ่งช่วง

### Script libraries

`Outside.script_file(root: str, path: str) -> Option<str> fails { script.engine.Failure }` reads a normalized relative Lua path through `model.contract.Files`. `Outside.Live` checks each component, refuses links, and accepts regular files of at most 1 MiB. `Outside.Nothing` returns no file. The reader is available before trust. Network and secret checks still apply inside required files.

`Outside.platform(op: model.contract.Primitive) -> Option<Vec<u8>>` delegates to `model.contract.ScriptCrypto.apply(op)`. The app and CLI install `mac.tls.Scripts` with `mac.tls.Cc` and `std.sys.Random`. Tests without platform access can use `model.contract.ScriptCrypto.Off`. The per-run `CollectionFiles` layer implements `script.api.libs.Source.read(path)` and `platform(op)`.

## `runner.grpc` สคริปต์ของ gRPC

ล้อมการเรียก gRPC หนึ่งสายด้วยฮุคสี่ช่วง (`before_call_start`, `before_message_send`, `after_message_receive`, `after_call_end`) ครบทั้งระดับ collection, โฟลเดอร์ และ request ตามลำดับของ HTTP (`before_*` จากนอกเข้าใน; `after_*` จากในออกนอกเมื่อเป็น `Sandwich` และจากนอกเข้าในเมื่อเป็น `Sequential`) รันบน worker เสมอ

```blood
pub fn runner.grpc.has_scripts(job: request.send.Job) -> bool
pub fn runner.grpc.channel() -> (Handle, Port)
pub fn runner.grpc.run(
    kit: runner.pipeline.Kit, move job: request.send.Job, move schema: Shared<net.grpc.schema.Book>,
    visit: runner.pipeline.Visit, move port: Port, post: |move News| -> ()
) needs { request.grpc.Calls, runner.pipeline.Outside, std.sys.Clock, std.tasks.Tasks }
```

- ชนิดหลัก: `enum News { Event(request.grpc.Event), Reviewed { review: runner.batch.Review, timeline: model.contract.Timeline } }`, `enum SayError { Script(str), Wire(request.grpc.Refusal), MissingSecret(Vec<str>), Closed }`, `struct Handle` (`say`, `say_json`, `finish`, `cancel`, `stop`, `abort`, `abort_call`, `is_cancelled`, `share`, `release`), `struct Board` (`new`, `put`, `get`, `remove`, `cancel`, `abort`, `stop`, `abort_all`, `release`) สำหรับหน้าต่างที่ไม่เก็บค่า linear ไว้ใน `State`
- **ไม่มีค่าใช้จ่ายเมื่อไม่มีสคริปต์**: เมื่อ `has_scripts(job)` เป็นเท็จ (หรือไฟล์มีแต่สคริปต์ HTTP) `run` เปิดสายตรงผ่าน `request.grpc.Calls` โดยไม่สร้าง VM หรือ `Review`
- **การพังและขอบเขตของแต่ละฮุค**:
  - `before_call_start` พัง → หยุดการเรียกก่อนเปิดสาย ไม่รัน `after_call_end`
  - `before_message_send` พัง → หยุดเฉพาะข้อความนั้นด้วยข้อความ `Message N: ...` (สำหรับ unary/server-stream สายไม่ถูกเปิดและไม่รัน `after_call_end`; สำหรับ client/bidi stream สายยังเปิดอยู่เพื่อส่งข้อความถัดไปได้)
  - `after_message_receive` พัง → รายงาน `Message N: ...` ใน `Review` แล้วรับข้อความถัดไปต่อจนจบสาย
  - `after_call_end` รันหนึ่งครั้งเสมอสำหรับทุกสายที่เปิดแล้ว ไม่ว่าจะจบปกติ (`Ended`), เกิดข้อผิดพลาด (`Failed` → `statusCode = 2`), หรือผู้ใช้กดยกเลิก (`Handle.cancel()` → `statusCode = 1`, `statusText = "Cancelled"`) ยกเว้นการหยุดทั้งระบบ (`visit.stop` / `Handle.abort()`)
- **สถานะ VM ต่อสายและหน่วยความจำ**: ใช้ `script.engine.Session` หนึ่ง VM ต่อสายและระดับ (เปิดเมื่อฮุคแรกของระดับนั้นทำงาน และปิดคืนหน่วยความจำทันทีเมื่อสายจบ) เพื่อลดต้นทุนต่อข้อความในสตรีม 100,000 ข้อความให้ต่ำกว่า 25 µs/ข้อความ หน่วยความจำทั้งหมดถูกนับใน `kit.memory` (`script.engine.Memory`) ตลอดอายุสายและเก็บกวาดเป็นระยะ ส่วนประวัติข้อความใน `bru.grpc.*.messages` ถูกจำกัดไว้ที่ `4,096` ข้อความ / `16 MiB` ต่อฝั่ง และช่องรับงานของ worker จำกัดคิวเพื่อทำ backpressure
- **ความน่าเชื่อถือและค่าลับ**: เหมือน HTTP ทุกประการ เมื่อ `trusted: false` สคริปต์เห็นข้อความ metadata, trailers และ statusText ที่ซ่อนค่าลับเป็น `<hidden>` (JSON ยังถูกต้อง), อ่าน/ปลูกตัวแปรลับไม่ได้, เพิ่มค่าลับลงใน metadata หรือข้อความไม่ได้, ย้ายสายที่มีค่าลับไป host/scheme/port อื่นไม่ได้ (`runner.pipeline.grpc_reach` / `grpc_misuse`), และตัวแปรที่คัดลอก `<hidden>` จากส่วนที่ถูกปิดจะถูกทิ้งด้วย twin check พร้อมข้อความ `runner.pipeline.BLIND` ส่วนงานทดสอบความเร็ว 100,000 ข้อความรันแบบ release ด้วย:
  `QUEUE_WAIT=600 tools/queue.sh alone tools/blood.sh test --release --show-output --tag slow pkg/runner/grpc/speed_tests.blood`

## `runner.load.stats` สถิติของการยิงโหลด

```blood
let tally = runner.load.stats.Tally.new()            // worker ละหนึ่งตัว
tally.answered(.{ status: 200, elapsed: ns, sent, received, passed: true })
tally.failed(.Timeout, sent, received)

let run = runner.load.stats.Run.new()                // ตัวคุมถือไว้ตัวเดียว
run.restart()                                        // หลังช่วงอุ่นเครื่อง
run.collect(mut tally)                               // ทุก worker ทุกวินาที แล้ว tally ว่างพร้อมนับต่อ
run.close_second()                                   // จุดหนึ่งบนกราฟ รวมวินาทีที่ไม่มีคำตอบ
run.result(duration_ns, connections, stopped)        // model.contract.LoadResult
```

- นับไม่จอง RAM ใหม่ `Tally` หนึ่งตัวใช้ราว 67 KB ไม่ว่ายิงกี่ครั้ง กราฟใช้เพิ่มราว 90 byte ต่อวินาที
- p50 ถึง p99.9 ต่างจากการคำนวณเต็มไม่เกิน 0.4% ส่วน min, max และจำนวนตรงทุกตัว
- เวลาของ request ที่ไม่ได้คำตอบไม่รวมใน latency
- `result` นับถึงวินาทีที่ปิดแล้ว ก่อนสรุปผลให้ `collect` แล้ว `close_second` ครั้งสุดท้าย
- `Tally` ไม่มี lock ใช้ได้จาก thread เดียว การส่งต่อระหว่าง thread เป็นหน้าที่ของเครื่องยนต์

## `runner.load.engine` สำหรับ L4

- `job(path: str, env: str, move variables: Vec<model.Variable>) -> request.send.Job` อ่านพาธเต็มในคอลเลกชัน หากใช้ `Job` จากแอป ต้องเติม `context.folders` ให้ครบจากโฟลเดอร์นอกสุดไปถึงโฟลเดอร์ของคำขอ
- `prepare(job: request.send.Job) -> Prepared` เรียกบน worker เพราะอ่าน Keychain และไฟล์ เติมตัวแปรครั้งเดียว สร้างคำขอใหม่เฉพาะเมื่อค่าต้องเปลี่ยน
- `Prepared.route(machine: net.proxy.Machine)` เรียกหลัง `prepare` และก่อน `secure` เลือก proxy ของรอบครั้งเดียว: ของคอลเลกชัน, ของแอป (`context.options.proxy`) หรือของเครื่องนี้ (`mac.proxy.now()`) ถ้าไม่เรียกจะต่อตรง คำยืนยันยังผูกกับปลายทาง PAC ได้ `Error.ProxyScript`
- `fixed(wire: model.contract.WireRequest) -> Prepared` ใช้เมื่อเติมทุกอย่างแล้ว ทั้งสองทางปฏิเสธ Digest และไฟล์รวมเกิน 16 MiB
- `Prepared.destination() -> view Target` ใช้ปลายทางนี้ขอยืนยันหลังเติมค่าเสมอ ส่วน `target(url: str) -> Target` ตรวจชื่อและพอร์ตจากข้อความดิบเท่านั้น
- `Prepared.method() -> view str` และ `address() -> view str` สำหรับแสดงผล ตัดข้อมูลลงชื่อเข้าใช้กับ query ออกแล้ว
- `Target` มี `host: str`, `port: u16`, `local: bool` แสดง `authority() -> str` แล้วขอยืนยันก่อนเรียก `consent(confirmation: str) -> Consent`
- ส่งชื่อพร้อมพอร์ตให้ตรงกัน ยอมรับข้อความว่างเฉพาะชื่อหรือหมายเลข loopback ที่เขียนตรง ๆ และไม่มีส่วนผู้ใช้ การเปลี่ยนปลายทางต้องขอใหม่
- `run(p: Prepared, consent: Consent, control: Control) -> model.contract.LoadResult` เรียกจากงานเบื้องหลัง ฟังก์ชันที่อาจล้มเหลวใช้ `fails { Error }`
- `Options` มี `connections: u32 = 50`, `streams: u32 = 0`, `workers: u32 = 1`, `count: u64`, `duration_ns: u64`, `rate: f64` (ครั้ง/วินาที), `warmup_ns: u64`, `timeout_ns: u64 = 5_000_000_000`
- ตัวเลือกอื่นเริ่มที่ 0 ระบุจำนวนหรือเวลาอย่างน้อยหนึ่งค่า เมื่อครบเวลาไม่นับงานที่ค้างเป็นคำตอบหรือความล้มเหลว แต่บอกจำนวนใน `waiting` และเวลาที่รวมการรอใน `with_waiting` อุ่นเครื่องแยกก่อนเริ่มนับ
- รุ่น HTTP ตาม `http_version` ของคำขอและคอลเลกชัน: `Auto` กับ `https` ถามเซิร์ฟเวอร์ด้วยการต่อครั้งเดียวก่อนเริ่มจับเวลา แล้วใช้การเชื่อมต่อนั้นต่อ · `Http2` ใช้ HTTP/2 เลย รวมถึง `http` · นอกนั้นใช้ HTTP/1.1
- HTTP/2: `connections` คือจำนวนคำขอพร้อมกัน ไม่ใช่จำนวนการเชื่อมต่อ `streams` คือจำนวนคำขอพร้อมกันต่อการเชื่อมต่อ ค่า 0 คือเท่าที่เซิร์ฟเวอร์รับ ไม่เกิน 100 จำนวนการเชื่อมต่อจริงอยู่ใน `LoadResult.lines` ทั้งผลระหว่างรันและผลสุดท้าย ซึ่งเป็น 0 เมื่อใช้ HTTP/1.1 ถ้าอยากได้การเชื่อมต่อเท่ากับคำขอพร้อมกันแบบ HTTP/1.1 ให้ตั้ง `streams` เป็น 1
- `Control { options: view Options, stop: view std.sync.Atomic<bool>, live: Option<view std.sync.Channel<model.contract.LoadResult>>, tls: Option<view request.send.Link> }`
- สร้างช่อง `live` ใหม่ทุกรอบ `run` ปิดช่องทุกทางออก รวมถึงเมื่อเริ่มไม่ได้หรือหยุดก่อนเริ่ม ผู้เรียกยังต้อง `release()` เมื่ออ่านจบ
- ตั้ง `stop` เป็นจริงเพื่อหยุด อ่าน `live` ทุกวินาที เมื่อช่องเต็มจะข้ามการแจ้งครั้งนั้น ผลถัดไปยังมีกราฟสะสมครบ ใช้ค่าคืนจาก `run` เป็นผลสุดท้าย
- ใช้ `std.tasks.PoolTasks` กับ `net.r#loop.Tcp` ถ้า `Prepared.secure() -> bool` เป็นจริง ใช้ 1 worker และ `mac.tls.Tls(link.options, link.report)` ส่ง `.Some(link)` จาก `request.send.Link.new()` แล้ว `release()` หลังจบ
- `Error.Sockets` หมายถึงซ็อกเก็ต พอร์ต หรือบัฟเฟอร์ของเครื่องนี้หมด ไม่มีผลสรุป ให้ทิ้งกราฟของรอบนั้น เมื่อ worker ล้มเหลวจะตั้ง `stop` เพื่อหยุด worker อื่น
- HTTP ใช้ได้ถึง min(96, connections) workers ส่วน `net.r#loop.Direct` ใช้ได้เมื่อมี worker เดียว

## `runner.report` ไฟล์รายงานของการรัน

```blood
let veil = request.send.Veil.new(secrets)            // ค่าลับทุกตัวที่การรันเปิดใช้
let sheet = runner.report.Sheet.new(.Json, head)     // .Json .Junit .Html
sheet.add(runner.report.row(move result, about, Keep {}, veil))   // ทีละผล ตามลำดับที่ได้จาก Event.Result
file.write(sheet.take())                             // เขียนส่วนที่เสร็จแล้ว ไม่ต้องเก็บทั้งไฟล์ใน RAM
file.write(sheet.finish(summary.elapsed_ns))
```

- `row` ซ่อนค่าลับทุกช่องก่อนเก็บ รวม cookie และส่วนท้ายของ `Authorization` ผู้เรียกส่งค่าลับให้ครบ
- `About.reason` คือคำอธิบายที่คนอ่านได้ ว่าทำไมข้ามหรือไม่ได้คำตอบ ถ้าว่างจะใช้ `Failure.detail`
- `Keep` เลือกว่าจะเก็บ header และ body ของฝั่งไหน body ที่ไม่ใช่ข้อความเก็บแค่ขนาด
- `.Html` คืนค่าว่างจาก `take` จนกว่าจะ `finish` เพราะยอดรวมอยู่บนสุด และแสดง body เฉพาะตัวที่มีปัญหา ไม่เกิน 2,000 ตัวอักษร
- ชื่อ field ใน JSON ตามรายงานของ Bruno โปรแกรมที่อ่านรายงานเดิมจึงอ่านได้
