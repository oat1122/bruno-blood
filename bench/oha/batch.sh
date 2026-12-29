#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?run via bench/oha/run.sh}"
export endpoint=$1 mode=$2
start=$3
clients=${4:-1}
tmp=$(mktemp -d "$PWD/bench/oha/.blood/batch.XXXXXX")
export tmp
cleanup() {
    kill "$pid" 2>/dev/null || :
    wait "$pid" 2>/dev/null || :
    rm -rf "$tmp"
}
if [[ $endpoint == http ]]; then
    url=http://127.0.0.1:18080/fast
    bench/server/.blood/server 4 &
else
    port=18443
    if [[ $endpoint == tls1.3 ]]; then port=18444; fi
    url=https://127.0.0.1:$port/fast
    bench/server/https.sh "${endpoint#tls}" > "$tmp/ca" &
fi
pid=$!
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
for ((i=0; i<100; i++)); do
    kill -0 "$pid" || exit 1
    if [[ $endpoint == http ]]; then
        if curl --noproxy '*' -fs --max-time 1 "$url" > "$tmp/body"; then break; fi
    elif [[ -s $tmp/ca ]]; then
        ca=$(cat "$tmp/ca")
        export ca
        if curl --noproxy '*' -fs --max-time 1 --cacert "$ca" "$url" > "$tmp/body"; then break; fi
    fi
    sleep .1
done
[[ $(cat "$tmp/body") == '{"ok":true}' ]]
oha=/Volumes/SSD1TB/caches/bench-rivals/dl-oha/oha
warm=(--http-version 1.1 --no-tui --disable-compression -w -t 5s -c 500 -z 1s --output-format quiet)
if [[ $endpoint != http ]]; then warm+=(--cacert "$ca"); fi
"$oha" "${warm[@]}" "$url"
if [[ $mode == full ]]; then
    export server_pid=$pid
    if [[ $endpoint == tls1.3 ]]; then
        server_pid=$(cat "${ca%/*}/server.pid")
    elif [[ $endpoint == tls1.2 ]]; then
        server_pid=$(cat "${ca%/*}/httpd.pid")
    fi
fi
rejected=0
for ((run=start; run<start+5; run++)); do
    threads=(10 1 2)
    connections=(50 500)
    if (( run % 2 == 0 )); then threads=(2 1 10); connections=(500 50); fi
    if (( clients == 2 )); then
        threads=(1)
        connections=(25 250)
        if (( run % 2 == 0 )); then connections=(250 25); fi
    fi
    for n in "${threads[@]}"; do
        for c in "${connections[@]}"; do
            until bench/oha/sample.sh "$url" "$n" "$c" "$clients" "$run" > "$tmp/sample"; do
                echo "Rejected run $run at t=$n c=$c clients=$clients" >&2
                jq -cs --argjson run "$run" --argjson threads "$n" --argjson c "$c" \
                    '{ $run,$threads,$c,results:map({summary,statusCodeDistribution,errorDistribution}) }' \
                    "$tmp"/*.json >> "bench/results/$endpoint-$mode-rejected.jsonl"
                rejected=$((rejected+1))
                if (( rejected > 3 )); then exit 1; fi
                jq -se 'any(.[]; .errorDistribution != {})' "$tmp"/*.json >/dev/null || exit 1
                sleep 1
            done
            kill -0 "$pid" || { echo 'server stopped during the run' >&2; exit 1; }
            cat "$tmp/sample"
        done
    done
done
