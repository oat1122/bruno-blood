#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?use tools/queue.sh}"
root=$PWD
name=$1
if [[ "$name" == stock ]]; then cd "$bin/reference"; fi
if [[ "$name" == v1 ]]; then cd "$bin/variants"; fi
"$root/tools/blood.sh" profile spike_engine.main --lines --runs 1 --no-checksum -- 50 > "$bin/$name.lines" 2>&1 || { cat "$bin/$name.lines"; exit 1; }
head -40 "$bin/$name.lines"
