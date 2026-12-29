#!/bin/bash
# กันเครื่องของผู้ใช้ค้าง: บังคับปิด Bruno ที่เราเปิด เมื่อ RAM เกิน 10 GB หรือ swap โตเกิน 2 GB
set -euo pipefail
work=$1
limit=${GUARD_BYTES:-10000000000}
swap_mb() { sysctl -n vm.swapusage | sed -E 's/.*used = ([0-9]+)\..*/\1/'; }
before=$(swap_mb)
peak=0
while :; do
    main=$(pgrep -f "MacOS/Bruno --user-data-dir=$work/" | head -1 || :)
    if [[ -n $main ]]; then
        pids=("$main" $(pgrep -P "$main" || :))
        used=$(footprint -f bytes $(printf -- '-p %s ' "${pids[@]}") 2>/dev/null | awk '$1=="phys_footprint:" {n+=$2} END {printf "%.0f", n}' || :)
        used=${used:-0}
        grown=$(( $(swap_mb) - before ))
        (( used > peak )) && { peak=$used; echo "$peak" > "$work/peak"; }
        why=
        (( used > limit )) && why="stopped at $(( limit / 1000000000 )) GB"
        (( grown > 2048 )) && why="stopped: swap grew $grown MB"
        if [[ -n $why ]]; then
            echo "$why" > "$work/stopped"
            kill -9 "${pids[@]}" 2>/dev/null || :
            exit
        fi
    fi
    sleep .4
done
