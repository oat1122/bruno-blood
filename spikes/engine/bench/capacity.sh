#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?use tools/queue.sh}"
here=spikes/engine
for workers in 2 4 6 6 4 2; do
    SERVER_WORKERS=$workers bash "$here/bench/server.sh" bash -ec '
        for c in 50 500; do
            bash "$here/bench/trial.sh" engine 1 "$c" "$SERVER_WORKERS"
        done
    ' | jq -ce '. + {workers:.run} | del(.run)'
done
