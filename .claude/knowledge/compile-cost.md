# เวลาและ RAM ตอน compile

**อาการ** ไม่แน่ใจว่าเครื่อง RAM 16 GB จะ compile พร้อมกันได้กี่ตัว หรือทำไม `blood check` รอบแรกใน worktree ใหม่นานเกือบนาที

วัดกับแอปเล็กที่ใช้ `ui` `ui.app` `ui.desktop` `http` `lua` `sql.sqlite` `grpc` พร้อมกัน (Blood 0.0.26, M4, RAM รวมทุก process ลูก) เก็บได้ครั้งเดียวต่อแถว และมี agent อื่นทำงานเบา ๆ อยู่ด้วย

| คำสั่ง | `BLOOD_JOBS` | เวลา | RAM สูงสุด |
|---|---|---|---|
| `check` cache ว่าง | 3 | 40.8 วิ | 1.9 GB |
| `check` cache ว่าง | 5 | 70.3 วิ | 2.0 GB |
| `check` แก้ 1 ไฟล์ | 3 | 0.7 วิ | น้อยมาก |
| `build --dev` cache ว่าง | 3 | 18.9 วิ | 1.7 GB |
| `build --dev` แก้ 1 ไฟล์ | 3 | 10.5 วิ | 1.2 GB |
| `build` (release) cache ว่าง | 3 | 32.7 วิ | 1.9 GB |
| `build` (release) | 5 | 29.1 วิ | 2.4 GB |

**สรุป** worker เกิน 3 แทบไม่ช่วย จึงใช้ `BLOOD_JOBS=3` และให้ compile พร้อมกันได้ 2 คำสั่ง (`tools/queue.sh compile`) การวัดความเร็วถือเครื่องคนเดียว (`tools/queue.sh alone`) binary แบบ release 7.9 MB

ยังไม่รู้: ตัวเลขเมื่อโค้ดของเราเองใหญ่ขึ้น วัดซ้ำทุกด่าน

**วันที่** 2026-12-29 (K1)
