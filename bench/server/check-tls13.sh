#!/bin/bash
set -euo pipefail
mkdir -p bench/server/.blood
if [[ -z ${BRUNO_QUEUE_HELD:-} ]]; then
    tools/blood.sh build bench.server.main --opt 3 -o bench/server/.blood/server
    bench/server/tls13.sh build
    exec tools/queue.sh "$0"
fi
tmp=$(mktemp -d "$PWD/bench/server/.blood/check.XXXXXX")
bench/server/.blood/server 1 &
plain=$!
bench/server/https.sh 1.3 > "$tmp/ca" &
pid=$!
cleanup() {
    kill "$pid" "$plain" 2>/dev/null || :
    wait "$pid" "$plain" 2>/dev/null || :
    rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
base=https://127.0.0.1:18444
for ((i=0; i<100; i++)); do
    kill -0 "$pid" "$plain"
    if [[ -s $tmp/ca ]]; then
        ca=$(cat "$tmp/ca")
        if curl --noproxy '*' -fs --max-time 1 --cacert "$ca" "$base/stats" | jq -e '.count==0' >/dev/null; then break; fi
    fi
    sleep .1
done
ssl=/opt/homebrew/bin/openssl
client=(-connect 127.0.0.1:18444 -servername localhost -verify_hostname localhost -CAfile "$ca" -verify_return_error -alpn http/1.1)
if "$ssl" s_client "${client[@]}" -tls1_2 -brief </dev/null > "$tmp/legacy" 2>&1; then exit 1; fi
"$ssl" s_client "${client[@]}" -tls1_3 </dev/null > "$tmp/info" 2>&1
grep -F 'ALPN protocol: http/1.1' "$tmp/info"
grep -F 'Verification: OK' "$tmp/info"
curl --noproxy '*' -fsS --cacert "$ca" -w 'tcp=%{time_connect}s through_tls=%{time_appconnect}s\n' "$base/stats" -o /dev/null
bash bench/server/check-routes.sh "$base" "$tmp" "$ca"
oha=/Volumes/SSD1TB/caches/bench-rivals/dl-oha/oha
for path in fast slow big big-line big-deep; do
    curl --noproxy '*' -fsS --max-time 10 "http://127.0.0.1:18080/$path" -o "$tmp/ref"
    curl --noproxy '*' -fsS --max-time 10 --cacert "$ca" "$base/$path" | cmp "$tmp/ref" -
    printf 'GET /%s HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\n\r\n' "$path" |
        "$ssl" s_client "${client[@]}" -tls1_3 -quiet 2>"$tmp/log" > "$tmp/packet"
    curl --noproxy '*' -ifsS --max-time 10 "http://127.0.0.1:18080/$path" | cmp "$tmp/packet" -
    "$oha" --cacert "$ca" --debug "$base/$path" > "$tmp/debug"
    grep -q 'status: 200' "$tmp/debug"
    LC_ALL=C sed -n 's/^    body: b\(".*"\),$/\1/p' "$tmp/debug" | jq -jr . | cmp "$tmp/ref" -
    echo "ok: /$path matches HTTP with curl, openssl and oha"
done
printf 'POST /counter HTTP/1.1\r\nHost: localhost\r\nContent-Length: 0\r\nConnection: close\r\n\r\n' |
    "$ssl" s_client "${client[@]}" -tls1_3 -quiet 2>"$tmp/log" > "$tmp/counter"
grep -q '^HTTP/1.1 200 OK' "$tmp/counter"
[[ $(tail -n 1 "$tmp/counter") == 1 ]]
"$oha" --cacert "$ca" --debug -m POST "$base/counter" > "$tmp/debug"
grep -q 'status: 200' "$tmp/debug"
grep -q 'body: b"2"' "$tmp/debug"
[[ $(curl --noproxy '*' -fsS --cacert "$ca" -X POST "$base/counter") == 3 ]]
echo "ok: shared counter across openssl, oha and curl"
load() {
    "$oha" --no-tui --cacert "$ca" --http-version 1.1 --disable-compression -w -t 5s -c 500 --output-format json "$@" "$base/fast" |
        jq -ce '.statusCodeDistribution["200"] as $n |
        if .errorDistribution=={} and .summary.successRate==1 and $n>=500 and .summary.totalData==11*$n
        then {ok:$n,seconds:.summary.total,errors:.errorDistribution} else error(tostring) end'
}
load -n 500 --disable-keepalive
load -z 3s
kill "$pid"
wait "$pid" || :
[[ ! -e ${ca%/*} ]]
echo 'ok: temporary credentials removed'
