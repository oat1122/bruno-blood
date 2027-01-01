#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export QUEUE_WAIT="${QUEUE_WAIT:-3400}"
# compat isn't a workspace member. Stage a private test workspace with the wire runner's dependencies.
stage=$(mktemp -d "$PWD"/compat/.wire.XXXXXXXX)
trap 'rm -r "$stage"' EXIT
mkdir "$stage/wire" "$stage/pkg"
cp -R pkg/model pkg/script pkg/convert pkg/net pkg/request pkg/collection pkg/store pkg/mac "$stage/pkg/"
cp -R vendor "$stage/"
awk 'BEGIN { print "Lock { deps: [" }
     /^    LockedDep / { block = ""; keep = 0 }
     { block = block $0 "\n" }
     /name: "(ansi|html|http|md|regex|schedule|tls|tls[.]io)"/ { keep = 1 }
     /^    }/ && keep { printf "%s", block }
     END { print "] }" }' package.lock > "$stage/package.lock"
sed '/via: .*watch/d;s/^    members:.*/    members: ["wire", "pkg\/*", "vendor\/*"]/' workspace.blood > "$stage/workspace.blood"
cp compat/wire/package.blood compat/wire/*.blood "$stage/wire/"
cd "$stage"
run_blood() {
    while :; do
        ../../tools/blood.sh "$@" && return 0
        code=$?
        [ "$code" = 75 ] || return "$code"
        sleep 2
    done
}
run_blood check --all-errors wire
run_blood lint wire
run_blood test wire --engine native --show-output "$@"
