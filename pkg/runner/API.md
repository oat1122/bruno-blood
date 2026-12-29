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
