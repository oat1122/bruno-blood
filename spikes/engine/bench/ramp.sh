#!/bin/sh
set -eu
root=$PWD
dir=$root/spikes/engine/.blood/guard
mkdir -p "$dir/app"
cp "$root/spikes/engine/bench/ramp.blood.in" "$dir/app/main.blood"
cd "$dir"
echo 'Workspace { members: ["app"], toolchain: "0.0.26" }' > workspace.blood
cat > app/package.blood <<'MANIFEST'
Package {
    name: "ramp"
    ffi: Ffi { symbols: ["proc_pidinfo", "proc_pid_rusage", "wait4"] }
}
MANIFEST
exec "$root/tools/blood.sh" build ramp.main --opt 3 -o "$dir/../ramp"
