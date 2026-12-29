#!/bin/sh
# Like reference.sh, stage pinned sources offline without changing the shared manifest.
set -eu
root=$PWD
base=$root/bench/server
src=/Volumes/SSD1TB/caches/blood-src/v0.0.26
mkdir -p "$base/.blood"
dir=$(mktemp -d "$base/.blood/tls.XXXXXX")
keys=
cleanup() {
    if [ -n "${keys:-}" ]; then rm -rf "$keys"; fi
    rm -rf "$dir"
}
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
cd "$dir"
mkdir bench pkg
cp -R "$src/pkg/tls" "$src/pkg/verify" pkg/
cat > workspace.blood <<'WORKSPACE'
Workspace {
    members: ["bench", "pkg/*"]
    toolchain: "0.0.26"
}
WORKSPACE
cat > bench/package.blood <<'MANIFEST'
Package {
    name: "bench"
    ffi: Ffi {}
    deps: [Dep { name: "tls", caps: [.Fs] }]
}
MANIFEST
for file in connection frame reactor replies routes settings state; do cp "$base/$file.blood" bench/; done
for file in "$base"/tls13/*.blood.in; do cp "$file" "bench/$(basename "$file" .in)"; done
case ${1:-build} in
    build) "$root/tools/blood.sh" build bench.server.main --opt 3 -o "$base/.blood/tls13" ;;
    test)
        keys=$(mktemp -d "${TMPDIR:-/tmp}/bruno-tls.XXXXXX")
        export K2_TLS_DIR=$keys
        sh "$base/certificates.sh"
        "$root/tools/blood.sh" test bench --release --show-output ;;
    check|lint) "$root/tools/blood.sh" "$1" bench ;;
    *) exit 2 ;;
esac
