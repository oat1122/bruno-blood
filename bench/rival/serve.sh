#!/bin/bash
# serve.sh <delayed|immediate> <คำสั่งของ rival-bench...>: ถือเครื่องคนเดียว เปิด server ทดสอบ วัด แล้วปิด
set -euo pipefail
if [[ -z ${BRUNO_QUEUE_HELD:-} ]]; then exec tools/queue.sh "$0" "$@"; fi
mode=$1
shift
base=http://127.0.0.1:18080
work=$PWD/build/rival
mkdir -p "$work"

# port ของเครื่องหมดได้หลังงานยิงโหลด: รอ TIME_WAIT หาย
for ((i=0; i<40; i++)); do
    (( $(netstat -an -p tcp | grep -c TIME_WAIT || :) < 1000 )) && break
    sleep 1
done
if curl --noproxy '*' -s --max-time 1 "$base/stats" >/dev/null; then echo "port 18080 มี server อื่นอยู่" >&2; exit 1; fi

guard=
bench/server/.blood/server 4 $([[ $mode == immediate ]] && echo immediate) &
server=$!
cleanup() {
    [[ -z $guard ]] || kill "$guard" 2>/dev/null || :
    kill "$server" 2>/dev/null || :
    wait "$server" 2>/dev/null || :
}
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
for ((i=0; i<100; i++)); do
    kill -0 "$server"
    curl --noproxy '*' -s --max-time 1 "$base/stats" >/dev/null && break
    sleep .1
done

rm -f "$work/stopped" "$work/peak"
if [[ $1 == body ]]; then
    bench/rival/guard.sh "$work" &
    guard=$!
fi
code=0
build/rival-bench "$@" --work "$work" || code=$?
curl --noproxy '*' -sf --max-time 5 "$base/stats" > "$work/stats.json"
exit "$code"
