#!/bin/bash
# Builds the S7 pool over Blood's own TLS, in a throwaway workspace, so that neither the shared manifest
# nor any pinned source changes: other/stage.sh [build|check]
set -euo pipefail
root=$PWD
here=$root/spikes/engine_tls
src=/Volumes/SSD1TB/caches/blood-src/v0.0.26
mkdir -p "$here/.blood"
dir=$(mktemp -d "$here/.blood/stage.XXXXXX")
trap 'rm -rf "$dir"' EXIT
trap 'exit 1' INT TERM HUP
app=$dir/app
mkdir -p "$app/loop" "$app/apple" "$dir/pkg"
cp "$here"/{histogram,meter,options,tally,crew}.blood "$app/"
cp -R "$here/h1" "$here/pool" "$app/"
rm -f "$app"/pool/*_tests.blood "$app"/h1/*_tests.blood
cp "$here"/apple/{block,route,trust}.blood "$app/apple/"
# The callbacks of the two Network.framework designs are not part of this program.
grep -v 'spike_engine_tls_on_\(state\|received\|sent\|batch\)"' "$here/apple/sys.blood" > "$app/apple/sys.blood"
cp "$here/loop/transport.blood" "$app/loop/"
cp "$here/other/main.blood.in" "$app/main.blood"
cp "$here/other/judge.blood.in" "$app/apple/judge.blood"
cp "$here/other/links.blood.in" "$app/loop/links.blood"
cp "$here/other/network.blood.in" "$app/loop/network.blood"
cp -R "$src/pkg/tls" "$src/pkg/verify" "$dir/pkg/"
python3 -I "$here/other/keep-chain.py" "$dir/pkg/tls"
printf 'Workspace {\n    members: ["app", "pkg/*"]\n    toolchain: "0.0.26"\n}\n' > "$dir/workspace.blood"
sed -e 's/^    ffi: Ffi {/    deps: [Dep { name: "tls", caps: [.Fs] }]\n    ffi: Ffi {/' \
    "$here/package.blood" > "$app/package.blood"
cd "$dir"
case ${1:-build} in
    build) "$root/tools/blood.sh" build spike_engine_tls.main --opt 3 -o "${OUT:-$here/.blood/blood}" ;;
    check) "$root/tools/blood.sh" check app ;;
    *) exit 2 ;;
esac
