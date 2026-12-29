#!/bin/bash
set -euo pipefail
mkdir -p bench/server/.blood
if [[ -z ${BRUNO_QUEUE_HELD:-} ]]; then
    tools/blood.sh build bench.server.main --opt 3 -o bench/server/.blood/server
    exec tools/queue.sh "$0"
fi
base=http://127.0.0.1:18080
tmp=$(mktemp -d "$PWD/bench/server/.blood/check.XXXXXX")
bench/server/.blood/server &
pid=$!
cleanup() {
    kill "$pid" 2>/dev/null || :
    wait "$pid" 2>/dev/null || :
    rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
request() { curl --noproxy '*' --max-time 5 -sS "$@"; }
for ((i=0; i<100; i++)); do
    kill -0 "$pid"
    if request "$base/stats" 2>/dev/null | jq -e '.count==0' >/dev/null; then break; fi
    sleep .1
done
kill -0 "$pid"
request -f -w '%{http_code} %{num_connects} %{time_total}\n' -o "$tmp/fast" "$base/fast" -o "$tmp/slow" "$base/slow" > "$tmp/times"
cmp "$tmp/fast" "$tmp/slow"
[[ $(cat "$tmp/fast") == '{"ok":true}' ]]
awk 'NR==1 && $2!=1 {exit 1} NR==2 && ($2!=0 || $3<0.020) {exit 1} END {if (NR!=2) exit 1}' "$tmp/times"
for path in big big-line big-deep; do
    [[ $(request -f "$base/$path" | wc -c) -eq 50000000 ]]
done
request -fX POST -c "$tmp/cookies" "$base/login" | jq -e '.token=="k2-test"' >/dev/null
request -fb "$tmp/cookies" "$base/me" | jq -e '.user=="test"' >/dev/null
request -fH 'Authorization: Bearer k2-test' "$base/me" | jq -e '.user=="test"' >/dev/null
[[ $(request -o /dev/null -w '%{http_code}' "$base/me") == 401 ]]
[[ $(request -fd '{"v":1}' "$base/items/1") == '{"v":1}' ]]
[[ $(request -f "$base/items/1") == '{"v":1}' ]]
[[ $(request -fX PUT -d '{"v":2}' "$base/items/1") == '{"v":2}' ]]
[[ $(request -f "$base/items/1") == '{"v":2}' ]]
[[ $(request -fX DELETE "$base/items/1") == '{"ok":true}' ]]
[[ $(request -fX POST "$base/counter") == 1 ]]
request -f "$base/stats" | jq -e '.count==15 and (.order|length)==10 and .order[0]=="POST /login" and .order[-1]=="POST /counter"' >/dev/null
request -fX POST "$base/reset" >/dev/null
/Volumes/SSD1TB/caches/bench-rivals/dl-oha/oha --no-tui -n 1000 -c 500 -t 5s --output-format json "$base/slow" |
    jq -e '.statusCodeDistribution["200"]==1000 and .summary.totalData==11000 and .summary.fastest>=0.020 and .summary.total<2' >/dev/null
request -f "$base/stats" | jq -e '.count==1000 and .order==[]' >/dev/null
echo "ok: HTTP/1.1 keep-alive, 3 x 50000000 bytes, auth, CRUD, counter, stats/reset, 1000 delayed requests at c=500"
