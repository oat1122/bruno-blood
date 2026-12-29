#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?use tools/queue.sh}"
for t in 1 10; do
    bash "$here/bench/trial.sh" oha "$t" 96 1 | jq -ce 'select(.maxBatch <= 80 and .batches > 1)'
done
for client in engine oha; do
    bash "$here/bench/trial.sh" "$client" 1 500 1
done
