#!/bin/sh
# รันหนึ่งคำสั่งโดยถือคิวเดียวของทั้งเครื่อง (compile หรือวัดความเร็ว)
# QUEUE_WAIT = วินาทีที่ยอมรอ · ออกด้วย 75 = คิวไม่ว่าง ไม่ใช่เทสต์ไม่ผ่าน
lock=/Volumes/SSD1TB/caches/blood/bruno-blood.lock
if [ -n "$BRUNO_QUEUE_HELD" ]; then exec "$@"; fi
lockf -k -t "${QUEUE_WAIT:-3600}" "$lock" env BRUNO_QUEUE_HELD=1 "$@"
code=$?
[ $code -eq 75 ] && echo "คิวไม่ว่าง: มีคำสั่งอื่นถือ $lock อยู่ ยังไม่ได้รันอะไร" >&2
exit $code
