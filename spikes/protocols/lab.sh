#!/bin/sh
set -eu
root=$PWD
base=$root/spikes/protocols
dir=$base/.blood/lab
mkdir -p "$dir/app"
cp -R "$base"/*.blood "$base/mac" "$dir/app/"
cp -R "$root/spikes/tls_a/objc" "$dir/"
cd "$dir"
sed 's/members: .*/members: ["app", "objc"]/' "$root/workspace.blood" > workspace.blood
blood_cmd=$root/tools/blood.sh
"$blood_cmd" pkg lock --offline
case "${1:-all}" in
    check|lint|test) "$blood_cmd" "$1" app ;;
    build) "$blood_cmd" build spike_protocols.main --dev -o probe ;;
    all)
        status=0
        "$blood_cmd" test app || status=$?
        "$blood_cmd" check app
        "$blood_cmd" lint app || status=$?
        "$blood_cmd" build spike_protocols.main --dev -o probe
        cd "$root"
        "$root/tools/queue.sh" sh "$base/run.sh"
        exit "$status"
        ;;
    *) exit 2 ;;
esac
