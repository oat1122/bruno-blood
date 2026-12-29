#!/bin/bash
set -euo pipefail
d=spikes/engine
mkdir -p "$d/.blood"
: "${PAIRS:=10}"
for c in 50 500; do
    workers=(1 2)
    if [[ $c == 50 ]]; then workers+=(10); fi
    for t in "${workers[@]}"; do
        dest="$d/.blood/c$c-t$t.jsonl"
        tools/queue.sh alone bash "$d/bench/server.sh" bash "$d/bench/pairs.sh" "$c" "$t" 1 "$PAIRS" oha engine > "$dest"
        wc -l "$dest"
    done
done
