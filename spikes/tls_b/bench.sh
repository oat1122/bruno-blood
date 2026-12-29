#!/bin/bash
set -euo pipefail
out=$(mktemp -d "${PWD%/*}/out/run.XXXXXX")
echo "results in $out"
/Volumes/SSD1TB/caches/bench-rivals/dl-oha/oha --help >"$out/oha-help.txt"
queued() {
    local rc
    while :; do
        "${queue:?}" ../server.sh ../round.sh "$@" "$out" && return 0
        rc=$?
        if [[ $rc != 75 ]]; then return "$rc"; fi
        sleep 2
    done
}
summary() { jq -Rs -f ../summary.jq "$out/runs.txt" | tee "$out/summary.json"; }
echo 'round client width req/s cpu_us/req switches/req peak_RSS_MiB Blood_allocs/req(-1=na)'
for ((round=1; round<=${ROUNDS:-10}; round++)); do queued "$round" pair; done
summary
queued 1 headroom
if jq -e 'any(.[]; .miss)' "$out/summary.json" >/dev/null; then
    for n in $(jq -r '.[]|select(.miss)|.width' "$out/summary.json"); do queued "$n" profile; done
    for round in {1..10}; do queued "$round" transport; done
    summary
fi
