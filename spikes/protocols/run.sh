#!/bin/sh
set -eu
root=$PWD
base=$root/spikes/protocols
dir=$(mktemp -d "$base/.blood/keys.XXXXXX")
peer=
cleanup() {
    if [ -n "$peer" ]; then kill "$peer" 2>/dev/null || true; fi
    rm -rf "$dir"
}
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
cd "$dir"
K2_TLS_DIR=$dir sh "$root/bench/server/certificates.sh" 2>cert.log || { cat cert.log; exit 1; }
/opt/homebrew/bin/openssl x509 -in ca.pem -outform DER -out ca.der
cp "$base/echo.proto" .
probe=$base/.blood/lab/probe
status=0
for mode in TLS-h2 prior ws ws-auto ws-drop wss wss-auto wss-drop grpc loop; do
    echo "[$mode]"
    : > port
    "$probe" peer "$mode" &
    peer=$!
    for i in $(seq 1 100); do
        if [ -s port ]; then break; fi
        kill -0 "$peer"
        sleep 0.03
    done
    test -s port
    if "$probe" client "$mode"; then
        wait "$peer" || status=$?
    else
        status=$?
        kill "$peer" 2>/dev/null || true
        wait "$peer" 2>/dev/null || true
    fi
    peer=
done
exit "$status"
