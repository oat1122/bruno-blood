# Codex ทำอะไรใน sandbox ได้บ้าง

**อาการ** `PermissionError: [Errno 1] Operation not permitted` ตอนเปิด socket, `fatal: Unable to create '.../.git/worktrees/.../index.lock': Operation not permitted`

**สาเหตุ** `workspace-write` ปิดเครือข่ายเป็นค่าเริ่มต้น และข้อมูล Git ของ worktree อยู่ใน `.git` ของ checkout หลัก ซึ่งอยู่นอกโฟลเดอร์ที่ให้สิทธิ์

**วิธีแก้**

- ใส่ `-c sandbox_workspace_write.network_access=true` แล้วต่อ `127.0.0.1` ได้
- ใส่ `--add-dir /Volumes/SSD1TB/caches/blood` แล้ว `tools/blood.sh` check และ test ได้
- commit จากใน sandbox ไม่ได้ ผู้ประสานงานเป็นคน commit
- ลองคำสั่งใน sandbox โดยไม่ใช้ model: `codex sandbox -c 'sandbox_mode="workspace-write"' … bash x.sh`

ทดสอบวงจรเขียน-ตรวจแล้ว: ใส่บั๊กที่เทสต์เดิมจับไม่ได้ในงานคนละชิ้น ทั้ง Claude และ Codex จับได้พร้อมเทสต์ที่ล้ม

**วันที่** 2026-12-29 (K0)
