#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?use tools/queue.sh}"
clock() {
    /bin/ps -p "$server" -o time= | awk -F: '{print $NF+60*$(NF-1)+(NF>2?3600*$(NF-2):0)}'
}
name=$1 threads=$2 c=$3 run=$4
curl --noproxy '*' -fsS -X POST "$url/reset" >/dev/null
before=$(clock)
case "$name" in
    engine|oha)
        if ! "$bin/ramp" "$name" "$c" "$threads" > "$bin/client.json" 2> "$bin/time"; then
            cat "$bin/time" "$bin/client.json" >&2
            exit 1
        fi
        after=$(clock)
        metrics=$(jq -ec '. + {user:(.userUs / 1e6),sys:(.sysUs / 1e6)} | del(.userUs,.sysUs)' "$bin/time")
        ;;
    stock|v1|v2|v3|rw)
        client="$bin/variants/$name"
        if [[ $name == stock ]]; then client="$bin/stock"; fi
        if ! /usr/bin/time -l "$client" "$c" > "$bin/client.json" 2> "$bin/time"; then
            cat "$bin/time" >&2
            exit 1
        fi
        after=$(clock)
        metrics=$(awk '
            / real .* user .* sys/ { user=$3; sys=$5 }
            /peak memory footprint/ {peak=$1}
            /voluntary context switches/ {switches+=$1}
            END {if (!peak || !user || !sys) exit 1
                 printf "{\"user\":%s,\"sys\":%s,\"peak\":%s,\"switches\":%s}",user,sys,peak,switches}
        ' "$bin/time") || { cat "$bin/time" >&2; exit 1; }
        ;;
    *) exit 2 ;;
esac
count=$(curl --noproxy '*' -fsS "$url/stats" | jq -er .count)
jq -ce --arg name "$name" --argjson t "$threads" --argjson c "$c" --argjson run "$run" \
    --argjson before "$before" --argjson after "$after" --argjson count "$count" --argjson usage "$metrics" \
    -f "$here/bench/check.jq" "$bin/client.json"
