# ความคืบหน้า

ผู้ประสานงานแก้คนเดียว · แผนอยู่ใน `docs/plan.md` · สถานะ: `ทำอยู่` `รอตรวจ` `เสร็จ` `ติด`

## ขั้น 0

| รหัส | สถานะ | ผู้เขียน | ผู้ตรวจ | branch | commit ล่าสุด | commit ที่ตรวจ | process | รอบแก้ | หลักฐาน |
|---|---|---|---|---|---|---|---|---|---|
| K0 | เสร็จ | ผู้ประสานงาน | – | main | ab588e1 | – | – | 0 | ทั้งสองค่ายเขียน ตรวจ และจับบั๊กที่ใส่ไว้ได้ `bench/stats` 15 เทสต์, `bench/memory` 12 เทสต์ |
| K1 | เสร็จ | ผู้ประสานงาน (แผนให้ X) | – | main | – | – | – | 0 | `.claude/knowledge/compile-cost.md` |
| K2 server + `oha` | เสร็จ | X astra high | C opus high | – | e32bc24 | bfcea32 | – | 1 | `bench/results/README.md` ผู้ตรวจพบบั๊ก 2 ข้อ แก้แล้วเทสต์ผ่าน 8 รอบติด |
| K2 server TLS 1.3 | เสร็จ | X astra high | ผู้ประสานงาน | – | b7146e0 | b7146e0 | – | 1 | `check-tls13.sh` ตรงทุก byte, `bench/results/tls1.3-full.json` |
| K2 วัด Bruno | ทำอยู่ | C opus high | X | feat/k2-bruno | 90786e4 | – | subagent | 0 | V1–V3 วัดแล้ว เหลือ V4–V7 |
| S1 ทาง A | รอสรุป | C opus max | – | feat/s1-a | e1ce120 | – | – | 0 | T1a–T1f ผ่าน ยกเว้น proxy ของ framework |
| S1 ทาง B | รอสรุป | X astra max | – | feat/s1-b | a6229d6 | – | – | 0 | T1a–T1e ผ่าน กำลังวัด TLS 1.3 |
| S2 ทาง A | ทำอยู่ | C opus max | – | feat/s2-a | – | – | subagent | 0 | – |
| S2 ทาง B | รอสรุป | X astra max | – | feat/s2-b | e89514d | – | – | 0 | V6 ผ่านแบบไม่เปิดหน้าต่าง |
| S3 | ทำอยู่ | X astra high | C | feat/s3 | – | – | codex exec | 0 | – |
| S4 | รอตรวจ | C opus high | X | feat/s4 | 9956b11 | – | – | 0 | ผู้ประสานงานรันซ้ำ 11/11 |
| S5 | ทำอยู่ | X astra high | C | feat/s5 | – | – | codex exec | 0 | – |
| S6 | รอตรวจ | C opus high | X | feat/s6 | 87c4512 | – | – | 0 | ผู้ประสานงานรันซ้ำ 8/8 |
| S7 | ทำอยู่ | X astra max | C | feat/s7 | – | – | codex exec | 0 | – |
| S8, G0 | รอ | – | – | – | – | – | – | 0 | S8 รอ S7, G0 รอช่องว่าง |

หมายเหตุ: ชิ้น `bench/stats` ถูก merge ก่อนผลตรวจออก ซึ่งผิดขั้นตอนข้อ 5 ผลตรวจออกมาแล้วโค้ดจริงผ่านทุกเทสต์ใหม่ ครั้งต่อไปรอผลตรวจก่อน
