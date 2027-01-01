# bruno-blood

แอปทดสอบ API สำหรับ macOS เขียนด้วยภาษา [Blood](https://blood-lang.org/) ทั้งตัว รวมหน้าจอที่วาดด้วย GPU เอง
ไม่มี Electron, React, Node หรือ webview ความสามารถอ้างอิงจาก [Bruno](https://github.com/usebruno/bruno) 4.4.0

![หน้าส่ง request](docs/design/screens/sent.png)

**ยังไม่พร้อมใช้กับข้อมูลจริง**: ส่วนเข้ารหัสและการเชื่อมต่อยังไม่ผ่านการตรวจความปลอดภัยจากคนนอก ใช้ข้อมูลทดสอบไปก่อน

## ทำอะไรได้

- ส่ง HTTP/1.1, HTTP/2, GraphQL, gRPC, WebSocket และ SSE
- รันทั้ง collection พร้อมกัน ตัวที่ต้องใช้ค่าจากตัวอื่นรอให้เอง และยิงโหลดพร้อมกราฟสด
- สคริปต์และเทสต์เขียนด้วย Lua นำเข้าจาก Bruno, Postman, Insomnia, OpenAPI และ WSDL โดยแปลง JavaScript เป็น Lua ให้
- เก็บทุกอย่างเป็นไฟล์ข้อความ `.api` ในเครื่อง รหัสและ token อยู่ใน Keychain จึง commit โฟลเดอร์ได้
- มี Git, mock server, cookies, terminal, Devtools และคำสั่งสำหรับ CI ที่ออกรายงาน JUnit

## เร็วแค่ไหน

วัดบน Mac เครื่องเดียวกันกับ Bruno 4.4.0 วิธีวัดอยู่ใน [bench/results](bench/results/README.md)

| วัดอะไร | Bruno 4.4.0 | bruno-blood |
|---|---:|---:|
| เปิดแอปซ้ำจนกดได้ | 1,540 ms | 126–143 ms |
| RAM ขณะว่าง | 351 MB | 58–60 MB |
| รัน 1,000 request ที่ server ตอบใน 20 ms | 71 วินาที | 1.4 วินาที |

## สร้างและใช้

ต้องใช้ macOS 15 ขึ้นไปบน Apple Silicon และ Xcode Command Line Tools เครื่องใหม่ให้สั่งบรรทัดแรกก่อน ซึ่งติดตั้ง Blood 0.0.26 ให้

```bash
tools/setup.sh
```

```bash
tools/mac/app.sh
```

```bash
open build/bruno-blood.app
```

## อ่านต่อ

| เรื่อง | ไฟล์ |
|---|---|
| วิธีใช้แอปและ command line | [docs/guide.md](docs/guide.md) |
| รูปแบบไฟล์ `.api` | [docs/format.md](docs/format.md) |
| สิ่งที่ต่างจาก Bruno โดยตั้งใจ | [docs/differences.md](docs/differences.md) |
| สถานะงานและใบงาน | [docs/progress.md](docs/progress.md), [docs/tasks](docs/tasks/README.md) |
| กติกาสำหรับคนและ agent ที่แก้โค้ด | [AGENTS.md](AGENTS.md) |
