#!/bin/bash
set -euo pipefail
endpoint=${1:-http}
mode=${2:-full}
case "$endpoint" in http|tls1.2|tls1.3) ;; *) exit 2 ;; esac
case "$mode" in full|capacity) ;; *) exit 2 ;; esac
mkdir -p bench/oha/.blood bench/server/.blood bench/results
if [[ $endpoint == http ]]; then
    tools/blood.sh build bench.server.main --opt 3 -o bench/server/.blood/server >&2
elif [[ $endpoint == tls1.3 ]]; then
    bench/server/tls13.sh build >&2
fi
clients=1
summary=summary
case ${3:-single} in
    single) suffix="" ;;
    repeat|confirm) suffix="-$3" ;;
    pairs) suffix="-pairs"; clients=2; summary=pairs ;;
    *) exit 2 ;;
esac
name=$endpoint-$mode$suffix
file=bench/results/$name
if [[ $mode == full ]]; then
    {
        date -u
        sw_vers
        /usr/sbin/sysctl machdep.cpu.brand_string hw.ncpu hw.memsize
        /Volumes/SSD1TB/caches/bench-rivals/dl-oha/oha --version
        echo "bench/oha/run.sh $endpoint $mode ${3:-single}"
    } > "$file.txt"
fi
for start in 1 6; do
    tools/queue.sh bench/oha/batch.sh "$endpoint" "$mode" "$start" "$clients" > "bench/oha/.blood/$name-$start"
done
cat "bench/oha/.blood/$name-"{1,6} > "$file.jsonl"
jq -s -f "bench/oha/$summary.jq" "$file.jsonl" | tee "$file.json"
