#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?use tools/queue.sh}"
curl --noproxy '*' -fsS -X POST "$url/reset" >/dev/null
"$bin/stock" 50 defaults | tee "$bin/defaults.json"
curl --noproxy '*' -fsS "$url/stats" | jq -e --slurpfile out "$bin/defaults.json" '.count == $out[0].success'
for c in 50 500; do
    bash "$here/bench/trial.sh" stock 1 "$c" 1
done
bash "$here/bench/sample.sh" stock 50
