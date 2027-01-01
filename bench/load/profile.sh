#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?}"
export BLOOD_OFFLINE=1
for client in baseline engine; do
    curl --noproxy '*' -fsS -X POST "$url/reset" >/dev/null
    if [[ $client == baseline ]]; then flag=--save; else flag=--compare; fi
    cp "$d/$client" "$d/profile-client"
    status=0
    tools/blood.sh profile --bin "$d/profile-client" --runs 3 --no-checksum "$flag" "$d/main.json" -- 50 || status=$?
    # Blood 0.0.26 also runs a separate allocation pass after the timed suite.
    curl --noproxy '*' -fsS "$url/stats" | jq -ce 'if .count!=500000*(1+3+1) then error(tostring) else {count} end'
    if [[ $status != 0 ]]; then exit "$status"; fi
done
