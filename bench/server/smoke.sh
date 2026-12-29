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
bash bench/server/check-routes.sh "$base" "$tmp"
