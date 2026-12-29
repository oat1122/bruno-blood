# ต้องใส่ caps และ grants อะไรให้ package หนักของ Blood

**อาการ** `authority approval required (no files modified)`, `rejected service_wiring: ui.app.run needs ui.WindowHost (.Ffi), which its external package was not granted`, `rejected undeclared_dep: sql.Row`

**สาเหตุ** `blood pkg add` เพิ่มทีละตัวไม่ผ่านเมื่อ package ลูกต้องใช้สิทธิ์ และ `ui.app` ไม่มีไฟล์ C แต่ยังต้องมี `allow_ffi: true`

**วิธีแก้** เขียนเองแล้วสั่ง `tools/blood.sh pkg lock` ชุดนี้ผ่าน `check` และ `build` แล้ว ตัวอย่างเต็มอยู่ใน commit `04fc374`

```blood
// package.blood
Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }
Dep { name: "ui.app", source: .Blood, allow_ffi: true }
Dep { name: "ui.desktop", source: .Blood, allow_ffi: true }
Dep { name: "lua", source: .Blood }
Dep { name: "http", source: .Blood, caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
Dep { name: "sql", source: .Blood, caps: [.Clock] }
Dep { name: "sql.sqlite", source: .Blood, caps: [.Clock, .Fs, .Stdio] }
Dep { name: "grpc", source: .Blood, caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }

// workspace.blood
Grant { via: ["http", "schedule"], caps: [.Clock] }
Grant { via: ["http", "tls"], caps: [.Fs] }
Grant { via: ["http", "tls.io"], caps: [.Fs, .Net] }
Grant { via: ["sql.sqlite", "bsqlite"], caps: [.Clock, .Fs, .Stdio] }
```

- ใช้ `sql.Row` หรือ `sql.Error` ต้องมี `sql` ใน `deps` เอง ใส่แค่ `sql.sqlite` ไม่พอ
- `http.Client.Host` รวม service ของเครื่องไว้แล้ว ใส่ `std.sys.Host` ซ้ำใน `provide` เดียวกันจะได้ `ambiguous_provider`

**วันที่** 2026-12-29 (K1)
