#!/bin/bash
# The server answers every request twice in one write. No connection may send a second request, whose
# answer would be the surplus one: SERVER_ROOT=spikes/engine_tls/.blood/double serve.sh double-check.sh
set -uo pipefail
for d in ring inline own; do
    curl -s --noproxy '*' -X POST --cacert "$ca" "$url/reset" > "$bin/body"
    line=$("$bin/tls" load ca="$bin/ca.der" conns=20 seconds=1 design=$d)
    served=$(curl -s --noproxy '*' --cacert "$ca" "$url/stats" | jq -s '.[0].count')
    jq -c --arg d $d --argjson served "$served" '{name: "answered twice, design \($d)", served: $served,
        right: (.dials == 20 and .success <= .dials and .errors == .dials and .sends == .dials and $served == .dials),
        success, sends, dials, errors, unasked}' <<< "$line"
done
