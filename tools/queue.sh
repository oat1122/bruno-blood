#!/bin/sh
# compile <คำสั่ง>: ใช้ช่องใดช่องหนึ่งจากสองช่อง และหลีกทางให้โปรแกรมอื่น · alone <คำสั่ง>: ถือทั้งสองช่อง ใช้ตอนวัดความเร็ว
# QUEUE_WAIT = วินาทีที่ยอมรอ · ออกด้วย 75 = คิวไม่ว่าง ยังไม่ได้รันอะไร ไม่ใช่เทสต์ไม่ผ่าน
dir=$("$(dirname "$0")/where.sh" cache)
mkdir -p "$dir"
one=$dir/bruno-blood.lock
two=$dir/bruno-blood-2.lock
wait=${QUEUE_WAIT:-3600}

mode=alone
case "$1" in compile | alone) mode=$1; shift ;; esac
[ $# -gt 0 ] || { echo "ใช้: tools/queue.sh compile|alone <คำสั่ง>" >&2; exit 64; }
if [ -n "$BRUNO_QUEUE_HELD" ]; then exec "$@"; fi

busy() { echo "คิวไม่ว่าง: รอเกิน $wait วินาที ยังไม่ได้รันอะไร" >&2; exit 75; }

if [ "$mode" = alone ]; then
    lockf -s -k -t "$wait" "$one" lockf -s -k -t "$wait" "$two" env BRUNO_QUEUE_HELD=1 "$@"
    code=$?
    [ $code -eq 75 ] && busy
    exit $code
fi

until=$(($(date +%s) + wait))
while :; do
    for lock in "$one" "$two"; do
        lockf -s -k -t 0 "$lock" nice -n 10 env BRUNO_QUEUE_HELD=1 "$@"
        code=$?
        [ $code -ne 75 ] && exit $code
    done
    [ "$(date +%s)" -ge $until ] && busy
    sleep 0.3
done
