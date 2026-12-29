#!/bin/sh
set -eu
root=$PWD
here=$root/spikes/engine
dir=$here/.blood/reference
src=/Volumes/SSD1TB/caches/blood-src/v0.0.26
mkdir -p "$dir/app" "$dir/pkg"
cd "$dir"
for p in http html schedule tls verify; do
    if [ ! -d "pkg/$p" ]; then cp -R "$src/pkg/$p" pkg/; fi
done
cat > workspace.blood <<'WORKSPACE'
Workspace {
    members: ["app", "pkg/*", "pkg/tls/io"]
    toolchain: "0.0.26"
}
WORKSPACE
cat > app/package.blood <<'MANIFEST'
Package {
    name: "spike_engine"
    deps: [Dep { name: "http", caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }]
}
MANIFEST
cp "$here/bench/stock.blood.in" app/main.blood
cp "$here/histogram.blood" app/
"$root/tools/blood.sh" build spike_engine.main --opt 3 -o "$here/.blood/stock"
