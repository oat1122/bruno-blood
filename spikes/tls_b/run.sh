#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export BLOOD_OFFLINE=1
./prepare.sh
blood=$PWD/../../tools/blood.sh
queue=$PWD/../../tools/queue.sh
retry() {
    local rc
    while :; do
        "$@" && return 0
        rc=$?
        if [[ $rc != 75 ]]; then return "$rc"; fi
        sleep 2
    done
}
case "${1:-}" in
    build) retry "$blood" build spike_tls_b.main -o out/client; exit ;;
    check)
        retry "$blood" test client/ --release --engine native
        retry "$blood" check
        retry "$blood" lint
        exit ;;
    functional|cancel|transport|proxy|bench|connect|native) ;;
    *) echo 'usage: run.sh build|check|functional|cancel|transport|connect|native|proxy|bench' >&2; exit 2 ;;
esac
[[ -x out/client ]] || retry "$blood" build spike_tls_b.main -o out/client
tmp=$(mktemp -d "$PWD/tmp.XXXXXX")
trap 'cd "$tmp" && find . -mindepth 1 -delete && cd .. && rmdir "$tmp"' EXIT
cd "$tmp"
../fixtures.sh
if [[ $1 == bench ]]; then
    ../bench.sh
elif [[ $1 == proxy ]]; then
    retry "$queue" ../server.sh ../checks.sh proxy
else
    retry "$queue" ../checks.sh "$1"
fi
