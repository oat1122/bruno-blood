#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?}"
export LC_ALL=C
export d=$PWD/bench/load/.blood protocol=$1
shift
export K2_TLS_DIR=$d/keys
if [[ $protocol == tls ]]; then
    export url=https://127.0.0.1:18444
    exe=tls13
else
    export url=http://127.0.0.1:18080
    exe=server
fi
"$d/$exe" "${SERVER_WORKERS:-4}" &
export server=$!
trap 'kill "$server" 2>/dev/null || true; wait "$server" 2>/dev/null || true' EXIT
sleep .6
kill -0 "$server"
"$@"
