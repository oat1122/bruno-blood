#!/bin/bash
set -eu
root=$PWD
base=$root/pkg/runner/batch
src=/Volumes/SSD1TB/caches/blood-src/v0.0.26/pkg
mkdir -p "$base/.blood"
stage=$(mktemp -d "$base/.blood/offline.XXXXXX")
trap 'rm -rf "$stage"' EXIT
trap 'exit 1' INT TERM HUP

mkdir -p "$stage/pkg/runner/batch"
cp -R pkg/{request,model,net,store,convert,collection,script,mac} vendor/{lua,yaml,brotli} "$src"/{verify,regex,http,html,schedule,tls} "$stage/pkg/"
sed -i '' 's/, source: .Blood//' "$stage"/pkg/*/package.blood
sed 's/members: .*/members: ["pkg\/*", "pkg\/tls\/io"]/' workspace.blood > "$stage/workspace.blood"
cp -R pkg/runner/plan pkg/runner/pipeline "$stage/pkg/runner/"
cp "$base"/*.blood "$stage/pkg/runner/batch/"
for file in "$base"/*.blood.in; do cp "$file" "$stage/pkg/runner/batch/$(basename "$file" .in)"; done
awk '
    /^    deps:/ && !/name: "script"/ { sub(/]$/, ", Dep { name: \"script\" }]") }
    /^}/ { print "    test_deps: [Dep { name: \"verify\" }]" }
    { print }
' pkg/runner/package.blood > "$stage/pkg/runner/package.blood"

cd "$stage"
case ${1:-test} in
    model) "$root/tools/blood.sh" test pkg/runner/batch/lifecycle_tests.blood --release --show-output ;;
    test) "$root/tools/blood.sh" test pkg/runner --release --show-output ;;
    check|lint) "$root/tools/blood.sh" "$1" pkg/runner ;;
    delay) "$root/tools/blood.sh" build runner.delay.main --opt 3 -o "$base/.blood/delay" ;;
    build) "$root/tools/blood.sh" build runner.batch.main --opt 3 -o "$base/.blood/client" ;;
    *) exit 2 ;;
esac
