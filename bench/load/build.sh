#!/bin/bash
set -euo pipefail
export BLOOD_OFFLINE=1
root=$PWD
d=$root/bench/load/.blood
mkdir -p "$d"
stage=$(mktemp -d "$d/build.XXXXXX")
mkdir "$stage"/{client,ramp,pkg}
for name in model net request runner mac store collection convert script; do
    cp -R "pkg/$name" "$stage/pkg/"
done
cp -R vendor/{brotli,yaml,lua} "$stage/pkg/"
cp bench/load/measure.blood.in "$stage/pkg/runner/load/engine/measure.blood"
cp bench/load/client.blood.in "$stage/client/main.blood"
cat > "$stage/client/package.blood" <<'MANIFEST'
Package {
    name: "client"
    ffi: Ffi {}
    deps: [
        Dep { name: "runner", caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }, Dep { name: "model" }
        Dep { name: "net", caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
        Dep { name: "request", caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }
        Dep { name: "mac", caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler], allow_ffi: true }
    ]
}
MANIFEST
sed 's|members: .*|members: ["client","ramp","pkg/*"]|' workspace.blood > "$stage/workspace.blood"
git show feat/s7:spikes/engine/bench/ramp.blood.in | sed 's|spikes/engine/.blood/engine|bench/load/.blood/engine|' > "$stage/ramp/main.blood"
echo 'Package { name: "ramp", ffi: Ffi { symbols: ["proc_pidinfo", "proc_pid_rusage", "wait4"] } }' > "$stage/ramp/package.blood"
(cd "$stage" && "$root/tools/blood.sh" build client.main --opt 3 -o "$d/engine")
if [[ ${1:-} == client ]]; then exit 0; fi
(cd "$stage" && "$root/tools/blood.sh" build ramp.main --opt 3 -o "$d/ramp")
tools/blood.sh build bench.server.main --opt 3 -o "$d/server"
sed -e 's|$base/.blood|$root/bench/load/.blood|g' bench/server/tls13.sh | sh
mkdir -p "$stage/base/net/"{h1,loop,pool}
git archive main pkg/net/h1 pkg/net/loop pkg/net/pool | tar -xf - -C "$stage/base"
for part in h1 loop pool; do cp "$stage/base/pkg/net/$part/"*.blood "$stage/base/net/$part/"; done
git show feat/s7:spikes/engine/main.blood |
    sed 's/spike_engine/net/g;s/{ net.r#loop.Tcp }/{ net.r#loop.Tcp, net.r#loop.Direct }/;s/batch: 96 \/ threads/batch: 96 \/ threads, per_connection: 10000/;s/begin + 3_000_000_000/begin + 60_000_000_000/' > "$stage/base/net/main.blood"
echo 'Package { name: "net", version: "0.1.0", ffi: Ffi {} }' > "$stage/base/net/package.blood"
echo 'Workspace { members: ["net"], toolchain: "0.0.26" }' > "$stage/base/workspace.blood"
(cd "$stage/base" && "$root/tools/blood.sh" build net.main --opt 3 -o "$d/baseline")
mkdir -p "$d/keys"
K2_TLS_DIR=$d/keys sh bench/server/certificates.sh
