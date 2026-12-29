#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?use run.sh}"
round=$1
kind=$2
out=$3
oha=/Volumes/SSD1TB/caches/bench-rivals/dl-oha/oha
client=../out/client
url=https://127.0.0.1:54833/ok
base=(--no-tui --ipv4 -t 3s --http-version 1.1 --disable-compression --insecure -H 'User-Agent: s1b' -w --output-format json)
status() {
    /usr/bin/curl -q -fsS --max-time 3 --noproxy '*' --cacert ca.pem 'https://127.0.0.1:54833/status?auto'
}
warm() { "$oha" "${base[@]}" -z 1s -c "$1" "$url" >warm.json; }
sample_client() {
    "$client" load "$1" 8 2>"$out/profile-$1.stats" &
    local pid=$!
    sleep 2
    /usr/bin/sample "$pid" 3 1 -file "$out/sample-$1.txt" || echo 'sample failed' >&2
    wait "$pid"
}
trial() {
    local width=$1 impl=$2 f
    f="$out/$round-$width-$impl"
    warm "$width"
    status >"$f.before"
    if [[ $impl = oha ]]; then
        "$client" measure "$oha" "${base[@]}" -z 6s -c "$width" "$url" >"$f.json" 2>"$f.stats"
        jq -er '
          select(.summary.successRate == 1 and .summary.total >= 5 and (.errorDistribution | length) == 0)
          | .statusCodeDistribution["200"] as $ok
          | select((.statusCodeDistribution | length) == 1 and $ok > 0 and .summary.totalData == 3*$ok)
          | "ok=\($ok) ns=\((.summary.total*1e9)|round) allocs=-1 warm_n=1"
        ' "$f.json" >>"$f.stats"
    else
        "$client" measure "$client" "$impl" "$width" 6 2>"$f.stats"
    fi
    status >"$f.after"
    awk -v run="$round" -v impl="$impl" -v n="$width" '
        {for(i=1;i<=NF;i++){split($i,p,"="); v[p[1]]=p[2]}}
        END {
            k=v["ok"]; if(k<=0 || v["ns"]<5000000000 || v["rss"]<=0 || v["warm_n"]<=0)exit 1
            printf "%d %s %d %.3f %.4f %.6f %.4f %.8f\n",run,impl,n,k*1e9/v["ns"],
                (v["user_us"]+v["sys_us"])/k,(v["voluntary"]+v["involuntary"])/k,
                v["rss"]/1048576,v["allocs"]/v["warm_n"]
        }' "$f.stats" | tee -a "$out/runs.txt"
}
case "$kind" in
    pair)
        for width in ${WIDTHS:-1 50 500}; do
            if ((round % 2)); then trial "$width" load; trial "$width" oha
            else trial "$width" oha; trial "$width" load; fi
        done ;;
    transport)
        for width in 1 50 500; do trial "$width" compare; done ;;
    profile)
        sample_client "$round" ;;
    headroom)
        warm 500
        status >"$out/headroom.before"
        for i in 1 2; do
            "$oha" "${base[@]}" -c 250 -z 6s "$url" >"$out/headroom-$i.json" &
            pids[$i]=$!
        done
        sleep 2
        status >"$out/headroom.during"
        wait "${pids[1]}"
        wait "${pids[2]}"
        status >"$out/headroom.after"
        jq -es 'select(all(.[]; .summary.successRate==1 and .summary.totalData == 3*.statusCodeDistribution["200"]))
              | map(.statusCodeDistribution["200"]/.summary.total) | add | "2x250 oha req/s \(.)"' "$out"/headroom-*.json
        grep -E '^(CPU|BusyWorkers|IdleWorkers|Conns)' "$out/headroom.during" ;;
    *) exit 2 ;;
esac
