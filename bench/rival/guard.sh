#!/bin/bash
# guard.sh <โฟลเดอร์ชั่วคราว> <pid ของ Bruno>: หนึ่งตัวต่อหนึ่งรอบ จบเองเมื่อ Bruno ตัวนั้นจบ
# กันเครื่องของผู้ใช้ค้าง: บังคับปิด Bruno เมื่อ RAM เกิน 10 GB หรือ swap โตเกิน 2 GB
set -euo pipefail
work=$1
main=$2
limit=${GUARD_BYTES:-10000000000}
swap_mb() { sysctl -n vm.swapusage | sed -E 's/.*used = ([0-9]+)\..*/\1/'; }
alive() { local state; state=$(ps -o stat= -p "$main" || :); [[ -n $state && $state != Z* ]]; }
family() {
    ps -axo pid=,ppid= | awk -v root="$main" '
        { parent[$1] = $2 }
        END { for (p in parent) for (q = p; q in parent; q = parent[q]) { if (q == root) { print p; break } if (q == parent[q]) break } }'
}
before=$(swap_mb)
peak=0
while alive; do
    pids=($(family))
    used=$(footprint -f bytes $(printf -- '-p %s ' "${pids[@]}") 2>/dev/null | awk '$1=="phys_footprint:" {n+=$2} END {printf "%.0f", n}' || :)
    used=${used:-0}
    grown=$(( $(swap_mb) - before ))
    if (( used > peak )); then peak=$used; echo "$peak" > "$work/peak"; fi
    why=
    if (( used > limit )); then why="over $(( limit / 1000000000 )) GB"; fi
    if (( grown > 2048 )); then why="swap grew $grown MB"; fi
    if [[ -n $why ]]; then
        echo "$why" > "$work/stopped"
        kill -9 "${pids[@]}" 2>/dev/null || :
        exit
    fi
    sleep .4
done
