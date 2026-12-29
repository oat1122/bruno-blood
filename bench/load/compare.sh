#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
dir=bench/load
for setting in http-50 http-500 tls-50; do
    protocol=${setting%-*}
    c=${setting#*-}
    n=10
    if [[ $protocol == tls ]]; then n=5; fi
    while :; do
        if tools/queue.sh alone bash "$dir/server.sh" "$protocol" bash "$dir/pairs.sh" "$c" "$n" > "$dir/$setting.jsonl"; then break
        else code=$?; if [[ $code != 75 ]]; then exit "$code"; fi; fi
    done
done
