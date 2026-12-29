#!/bin/bash
# Starts the TLS test server with a throwaway CA, runs the given command, stops the server.
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?use tools/queue.sh}"
export LC_ALL=C BLOOD_OFFLINE=1
export here=$PWD/spikes/engine_tls
export bin=$here/.blood
export url=https://127.0.0.1:18444
export oha=/Volumes/SSD1TB/caches/bench-rivals/dl-oha/oha
: > "$bin/ca"
# SERVER_ROOT: a copy of the server that misbehaves on purpose, see double.sh
(cd "${SERVER_ROOT:-.}" && exec bench/server/https.sh 1.3 "${SERVER_WORKERS:-4}") > "$bin/ca" 2> "$bin/server.log" &
script=$!
trap 'kill "$script" 2>/dev/null || true; wait "$script" 2>/dev/null || true' EXIT
trap 'exit 1' INT TERM HUP
for ((i=0;i<100;i++)); do
    kill -0 "$script"
    if [[ -s $bin/ca ]] && curl --noproxy '*' -fs --cacert "$(tail -1 "$bin/ca")" --max-time 1 "$url/fast" > "$bin/body"; then break; fi
    sleep .1
done
[[ $(cat "$bin/body") == '{"ok":true}' ]]
ca=$(tail -1 "$bin/ca")
export ca
server=$(cat "${ca%/*}/server.pid")
export server
/opt/homebrew/bin/openssl x509 -in "$ca" -outform der -out "$bin/ca.der"
"$@"
