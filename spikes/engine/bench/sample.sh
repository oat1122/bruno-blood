#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?use tools/queue.sh}"
name=$1
shift
curl --noproxy '*' -fsS -X POST "$url/reset" >/dev/null
client="$bin/$name"
if [[ "$name" == v1 ]]; then client="$bin/variants/v1"; fi
"$client" "$@" > "$bin/$name-sampled.json" &
pid=$!
sleep .3
/usr/bin/sample "$pid" 2 1 -file "$bin/$name.sample"
wait "$pid"
cat "$bin/$name-sampled.json"
curl --noproxy '*' -fsS "$url/stats" | jq -e --slurpfile out "$bin/$name-sampled.json" '.count == $out[0].success'
sed -n '/Sort by top of stack/,/^$/p' "$bin/$name.sample"
