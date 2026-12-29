#!/bin/bash
# One held-queue round against the shared TLS 1.3 bench server. usage: tls13.sh <bruno-blood main> <out> <round>
set -euo pipefail
main=$1 out=$2 round=$3
here=$(cd "$(dirname "$0")" && pwd)
[[ -n ${BRUNO_QUEUE_HELD:-} ]] || exec "$here/../../tools/queue.sh" "$here/tls13.sh" "$@"
oha=/Volumes/SSD1TB/caches/bench-rivals/dl-oha/oha
client=$here/out/client
url=https://127.0.0.1:18444/fast
base=(--no-tui --ipv4 -t 5s --http-version 1.1 --disable-compression --insecure -H 'User-Agent: s1b' --output-format json)
mkdir -p "$out"
cd "$main"
bench/server/https.sh 1.3 4 >"$out/ca" 2>"$out/server.log" &
server=$!
trap 'kill $server 2>/dev/null; wait $server 2>/dev/null || :' EXIT
for ((i=0; i<100; i++)); do nc -z 127.0.0.1 18444 2>/dev/null && break; sleep .1; done
"$oha" "${base[@]}" -z 1s -c 50 "$url" >/dev/null
trial() {
    local f="$out/$round-$1-$2" cmd
    if [[ $2 == oha ]]; then
        "$client" measure "$oha" "${base[@]}" -w -z 5s -c "$1" "$url" >"$f.json" 2>"$f.stats"
        jq -er 'select(.summary.successRate==1 and (.errorDistribution|length)==0 and .summary.totalData==11*.statusCodeDistribution["200"])
            | "ok=\(.statusCodeDistribution["200"]) ns=\((.summary.total*1e9)|round)"' "$f.json" >>"$f.stats"
    else
        "$client" measure "$client" load13 "$1" 5 2>"$f.stats" || { echo "$round $2 $1 FAILED $(grep -v rss "$f.stats" | head -2 | tr '\n' ' ')"; return 0; }
    fi
    awk -v r="$round" -v i="$2" -v n="$1" '{for(j=1;j<=NF;j++){split($j,p,"=");v[p[1]]=p[2]}}
        END{printf "%d %s %d %.0f %.2f %.1f\n",r,i,n,v["ok"]*1e9/v["ns"],(v["user_us"]+v["sys_us"])/v["ok"],v["rss"]/1048576}' "$f.stats" | tee -a "$out/runs.txt"
}
for width in ${WIDTHS:-1 50 500}; do
    if ((round % 2)); then trial "$width" mac; trial "$width" oha; else trial "$width" oha; trial "$width" mac; fi
done
