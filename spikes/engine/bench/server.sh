#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?use tools/queue.sh}"
export LC_ALL=C
export here=$PWD/spikes/engine
export bin=$here/.blood
export url=http://127.0.0.1:18080
export oha=/Volumes/SSD1TB/caches/bench-rivals/dl-oha/oha
export BLOOD_OFFLINE=1
"$bin/server" "${SERVER_WORKERS:-4}" &
export server=$!
trap 'kill "$server" 2>/dev/null || true; wait "$server" 2>/dev/null || true' EXIT
trap 'exit 1' INT TERM HUP
for ((i=0;i<100;i++)); do
    kill -0 "$server"
    if curl --noproxy '*' -fs --max-time 1 "$url/fast" > "$bin/body"; then break; fi
    sleep .1
done
kill -0 "$server"
[[ $(cat "$bin/body") == '{"ok":true}' ]]
"$@"
