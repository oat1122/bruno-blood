#!/bin/bash
# The server is killed while requests are out: every connection must fail once, and nothing may crash
# or be left behind: serve.sh dies.sh <design>
set -uo pipefail
"$bin/tls" load conns=50 seconds=3 design="$1" ca="$bin/ca.der" > "$bin/dies" 2>> "$bin/err" &
run=$!
sleep 1
kill -9 "$server"
wait "$run"; code=$?
jq -c --arg d "$1" --argjson code $code '{name: "server killed, design \($d)", exit: $code,
    right: (.success > 0 and .errors == 50 and .dials == 50 and .timeouts == 0 and .unclean == 0 and .sends == .success + 50),
    success, sends, dials, errors, timeouts, unclean}' "$bin/dies"
