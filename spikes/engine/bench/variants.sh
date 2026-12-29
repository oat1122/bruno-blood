#!/bin/bash
set -euo pipefail
export BLOOD_OFFLINE=1
root=$PWD
here=$root/spikes/engine
dir=$here/.blood/variants
mkdir -p "$dir/app"
cd "$dir"
echo 'Workspace { members: ["app"], toolchain: "0.0.26" }' > workspace.blood
cp "$here"/*.blood app/
cp -R "$here"/{h1,loop,pool} app/

build() {
    "$root/tools/blood.sh" build spike_engine.main --opt 3 -o "$dir/$1"
}
build v3
sed -e '/^    priv previous/d' \
    -e 's/, previous: std.bytes.Bytes.with_capacity(512)//' \
    -e '/^    let first = d.phase/,/^priv fn parse(/d' \
    "$here/h1/response.blood" > app/h1/response.blood
build v2
cp "$dir/v2" "$dir/rw"
sed -e 's/std.os.read(fd, mut dst)/std.os.recv(fd, mut dst)/' \
    -e 's/std.os.Libc.write(io.links\[i\].raw, src)?.to_u64()/std.os.send(fd, src)?/' \
    "$here/loop/tcp.blood" > app/loop/tcp.blood
build v1
