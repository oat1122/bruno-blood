#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export BLOOD_OFFLINE=1
./prepare.sh
blood=$PWD/../../tools/blood.sh
export queue=$PWD/../../tools/queue.sh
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
    functional|cancel|transport|proxy|bench|connect|native|profile) ;;
    *) echo 'usage: run.sh build|check|functional|cancel|transport|connect|native|proxy|bench' >&2; exit 2 ;;
esac
[[ -x out/client ]] || retry "$blood" build spike_tls_b.main -o out/client
# macOS Apache cannot read /Volumes, so fixtures live in TMPDIR next to links to these scripts.
base=$(mktemp -d "${TMPDIR:-/tmp}/s1b.XXXXXX")
trap 'cd / && find "$base" -mindepth 1 -delete && rmdir "$base"' EXIT
for f in fixtures checks server apache bench round; do ln -s "$PWD/$f.sh" "$base/"; done
ln -s "$PWD/out" "$PWD/summary.jq" "$base/"
mkdir "$base/run"
cd "$base/run"
../fixtures.sh
if [[ $1 == bench ]]; then
    ../bench.sh
elif [[ $1 == profile ]]; then
    retry "$queue" ../server.sh ../round.sh "${2:-500}" profile "${PWD%/*}/out"
elif [[ $1 == proxy ]]; then
    retry "$queue" ../server.sh ../checks.sh proxy
else
    retry "$queue" ../checks.sh "$1"
fi
