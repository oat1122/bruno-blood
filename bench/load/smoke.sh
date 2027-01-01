#!/bin/bash
set -euo pipefail
root=$PWD
d=$root/bench/load/.blood
export BLOOD_OFFLINE=1
if [[ -z ${BRUNO_QUEUE_HELD:-} ]]; then
    mkdir -p "$d"
    stage=$(mktemp -d "$d/cli.XXXXXX")
    mkdir "$stage/pkg"
    for name in model net request runner mac store collection convert; do cp -R "pkg/$name" "$stage/pkg/"; done
    cp -R vendor/{brotli,yaml} "$stage/pkg/"
    cp -R apps/cli "$stage/"
    sed -i '' 's/mac.keychain.Security, //;s/mac.keychain.Login(mac.keychain.SERVICE.clone())/model.contract.Secrets.Fake/' "$stage/cli/main.blood"
    echo 'Workspace { members: ["cli","pkg/*"], toolchain: "0.0.26" }' > "$stage/workspace.blood"
    (cd "$stage" && "$root/tools/blood.sh" build cli.main --opt 3 -o "$d/test-cli")
    exec tools/queue.sh alone bash bench/load/server.sh http bash bench/load/smoke.sh
fi
dir=$d/shop
mkdir -p "$dir"/{orders,environments}
printf 'collection 1\nname: Shop\n' > "$dir/collection.api"
printf 'folder 1\nname: Orders\n\n[vars.pre]\nroute: fast\n' > "$dir/orders/folder.api"
printf 'environment 1\nname: Local\n\n[vars]\nbase: http://127.0.0.1:18080\n@secret\ntoken:\n' > "$dir/environments/local.api"
file=$dir/orders/one.api
printf 'http 1\nname: One\nmethod: GET\nurl: {{base}}/{{route}}\n\n[headers]\nX-Test: {{token}}\n' > "$file"
cli=("$d/test-cli" load "$file" --env Local --var token=made-up-only)
curl --noproxy '*' -fsS -X POST "$url/reset" > /dev/null
"${cli[@]}" -c 7 -n 103 --json - > "$d/one.json"
jq -ce '.result | select(.requests==103 and .failures==0 and .statuses==[{"status":200,"count":103}]) | {requests,failures,statuses}' "$d/one.json"
! grep -Fq made-up-only "$d/one.json" || exit 1
curl --noproxy '*' -fsS "$url/stats" | jq -ce 'select(.count==103) | {count}'
expect_exit() {
    local want=$1 got=0
    shift
    "$@" > "$d/out" 2> "$d/err" || got=$?
    [[ $got == "$want" ]] || { cat "$d/err"; exit 1; }
    echo "exit=$got"
}
expect_exit 1 "${cli[@]}" -n 2 --min-rate 1000000000 --json "$d/report.json"
grep -q -- '--min-rate' "$d/err"
jq -e '.result.requests==2' "$d/report.json" >/dev/null
curl --noproxy '*' -fsS "$url/stats" | jq -ce 'select(.count==105) | {count}'
! grep -Fq made-up-only "$d/out" "$d/err" "$d/report.json" || exit 1
expect_exit 2 "${cli[@]}" -n 0
expect_exit 2 "${cli[@]}" -n 1 --yes localhost:18080
expect_exit 3 "${cli[@]}" -n 1 --var 'base=not-a-url:---'
"${cli[@]}" -c 7 -d 5s --json - > "$d/interrupted.json" &
pid=$!
sleep .4
kill -INT "$pid"
wait "$pid"
jq -ce '.result | select(.stopped and .requests>0 and .duration_ns<1000000000) | {stopped,failures}' "$d/interrupted.json"
