# runner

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

- `job(path: str, env: str, move variables: Vec<model.Variable>) -> request.send.Job` อ่านพาธเต็มในคอลเลกชัน หากมี Job จากแอปแล้วใช้ได้เลย
- `prepare(job: request.send.Job) -> Prepared` เติมตัวแปร อ่านค่าลับและไฟล์ครั้งเดียว สร้างคำขอใหม่เฉพาะเมื่อค่าต้องเปลี่ยน
- `fixed(wire: model.contract.WireRequest) -> Prepared` ใช้เมื่อเติมทุกอย่างแล้ว ทั้งสองทางปฏิเสธ Digest และไฟล์รวมเกิน 16 MiB
- `Prepared.destination() -> view Target` ดูปลายทางจริงหลังเติมค่า หรือใช้ `target(url: str) -> Target` เมื่อมี URL แล้ว
- `Prepared.method() -> view str` และ `address() -> view str` สำหรับแสดงผล ตัดข้อมูลลงชื่อเข้าใช้กับ query ออกแล้ว
- `Target` มี `host: str`, `port: u16`, `local: bool` แสดง `authority() -> str` แล้วขอยืนยันก่อนเรียก `consent(confirmation: str) -> Consent`
- ส่งชื่อพร้อมพอร์ตให้ตรงกัน ยอมรับข้อความว่างเฉพาะเครื่องนี้ การเปลี่ยนปลายทางต้องขอใหม่
- `run(p: Prepared, consent: Consent, control: Control) -> model.contract.LoadResult` เรียกจากงานเบื้องหลัง ฟังก์ชันที่อาจล้มเหลวใช้ `fails { Error }`
- `Options` มี `connections: u32 = 50`, `workers: u32 = 1`, `count: u64`, `duration_ns: u64`, `rate: f64` (ครั้ง/วินาที), `warmup_ns: u64`, `timeout_ns: u64 = 5_000_000_000`
- ตัวเลือกอื่นเริ่มที่ 0 ระบุจำนวนหรือเวลาอย่างน้อยหนึ่งค่า เมื่อครบเวลาไม่นับงานที่ค้าง อุ่นเครื่องแยกก่อนเริ่มนับ
- `Control { options: view Options, stop: view std.sync.Atomic<bool>, live: Option<view std.sync.Channel<model.contract.LoadResult>>, tls: Option<view request.send.Link> }`
- ตั้ง `stop` เป็นจริงเพื่อหยุด อ่าน `live` ทุกวินาที เมื่อช่องเต็มจะข้ามการแจ้งครั้งนั้น ผลถัดไปยังมีกราฟสะสมครบ ใช้ค่าคืนจาก `run` เป็นผลสุดท้าย
- ใช้ `std.tasks.PoolTasks` กับ `net.r#loop.Tcp` ถ้า `Prepared.secure() -> bool` เป็นจริง ใช้ 1 worker และ `mac.tls.Tls(link.options, link.report)` ส่ง `.Some(link)` จาก `request.send.Link.new()` แล้ว `release()` หลังจบ
- HTTP ใช้ได้ถึง min(96, connections) workers ส่วน `net.r#loop.Direct` ใช้ได้เมื่อมี worker เดียว
