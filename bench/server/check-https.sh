#!/bin/bash
set -euo pipefail
if [[ -z ${BRUNO_QUEUE_HELD:-} ]]; then exec tools/queue.sh "$0"; fi
mkdir -p bench/server/.blood
tmp=$(mktemp -d "$PWD/bench/server/.blood/verify.XXXXXX")
stop() {
    if [[ -n ${pid:-} ]]; then
        kill "$pid" 2>/dev/null || :
        wait "$pid" 2>/dev/null || :
        pid=
    fi
}
cleanup() { stop; rm -rf "$tmp"; }
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
for version in 1.2 1.3; do
    bench/server/https.sh "$version" > "$tmp/ca" &
    pid=$!
    for ((i=0; i<100; i++)); do
        kill -0 "$pid" || exit 1
        if [[ -s $tmp/ca ]]; then
            ca=$(cat "$tmp/ca")
            if curl --noproxy '*' -fs --max-time 2 --cacert "$ca" "https://127.0.0.1:18443/fast" > "$tmp/body"; then break; fi
        fi
        sleep .1
    done
    [[ $(cat "$tmp/body") == '{"ok":true}' ]]
    for protocol in 1.2 1.3; do
        if /opt/homebrew/bin/openssl s_client -connect 127.0.0.1:18443 "-tls1_${protocol#1.}" \
            -CAfile "$ca" -verify_ip 127.0.0.1 -verify_return_error -brief </dev/null >"$tmp/handshake" 2>&1; then
            [[ $version == "$protocol" ]]
            grep -F "Protocol version: TLSv$version" "$tmp/handshake"
        else
            [[ $version != "$protocol" ]] || { cat "$tmp/handshake" >&2; exit 1; }
        fi
    done
    stop
    [[ ! -e $ca ]]
done
