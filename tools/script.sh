#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export QUEUE_WAIT=3400
stage=$(mktemp -d "$PWD"/compat/script/.stage.XXXXXXXX)
trap 'rm -r "$stage"' EXIT
mkdir "$stage/checks" "$stage/pkg"
cp -R pkg/model pkg/script pkg/convert pkg/net pkg/request pkg/runner pkg/collection pkg/store pkg/mac "$stage/pkg/"
cp -R vendor "$stage/"
# เทสต์ของ package อื่นต้องการสิทธิ์ที่ชุดเทียบนี้ไม่มี
find "$stage/pkg" -name '*_tests.blood' -exec rm {} +
awk 'BEGIN { print "Lock { deps: [" }
     /^    LockedDep / { block = ""; keep = 0 }
     { block = block $0 "\n" }
     /name: "(ansi|regex|http|html|md|schedule|tls|tls[.]io)"/ { keep = 1 }
     /^    }/ && keep { printf "%s", block }
     END { print "] }" }' package.lock > "$stage/package.lock"
sed '/via: .*watch/d;s/^    members:.*/    members: ["checks", "pkg\/*", "vendor\/*"]/' workspace.blood > "$stage/workspace.blood"
cp compat/script/*.blood "$stage/checks/"
printf 'D18 synthetic image bytes\n' > "$stage/bruno.png"
(
    cd compat/references/formats/packages/bruno-tests/collection
    find scripting echo asserts response-parsing environments -name '*.bru.json' | sed 's/\.bru\.json$//' | LC_ALL=C sort
) > "$stage/files"
cd "$stage"
run_blood() {
    while :; do
        ../../../tools/blood.sh "$@" && return 0
        code=$?
        [ "$code" = 75 ] || return "$code"
        sleep 2
    done
}
run_blood check --all-errors checks
run_blood lint checks
run_blood test checks/crypto.blood checks/compare_tests.blood --engine native --show-output
