#!/bin/sh
# Stage the pinned HTTP package offline, without changing the workspace lock or source.
set -eu
root=$PWD
src=/Volumes/SSD1TB/caches/blood-src/v0.0.26
mkdir -p bench/server/.blood
dir=$(mktemp -d "$root/bench/server/.blood/http.XXXXXX")
cd "$dir"
trap 'rm -rf "$dir"' EXIT
mkdir app pkg
for p in http html schedule tls verify; do cp -R "$src/pkg/$p" pkg/; done
cat > workspace.blood <<'WORKSPACE'
Workspace {
    members: ["app", "pkg/*", "pkg/tls/io"]
    toolchain: "0.0.26"
}
WORKSPACE
cat > app/package.blood <<'MANIFEST'
Package {
    name: "reference"
    deps: [Dep { name: "http", caps: [.Clock, .Fs, .Net, .Process, .Random, .Scheduler] }]
}
MANIFEST
cat > app/main.blood <<'BLOOD'
namespace reference

priv struct Fixed {}

impl http.Handler for Fixed {
    fn check_head(mut _h: Self, _head: http.RequestHead, _rx: [u8], _date: [u8], mut _tx: std.bytes.Bytes) -> bool { true }

    fn handle(mut _h: Self, _req: http.WireRequest, _rx: [u8], _date: [u8], _close: bool, mut tx: std.bytes.Bytes) {
        tx.push_str("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: 11\r\n\r\n{\"ok\":true}")
    }
}

pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    let cfg = http.Config {}
    let c = http.Conn.open(cfg, 0)
    let h = Fixed {}
    let now = http.Now { ms: 0, date: [0u8; 37] }
    let samples = Vec.with_capacity<u64>(10)
    let allocated: u64 = 0
    for run in 0u64..11 {
        let allocs = std.perf.heap_allocs()
        let begin = std.perf.now_ns()
        for _ in 0u64..200_000 {
            c.rx.push_str(SAMPLE)
            http.received_with(mut c, mut h, cfg, now)
            assert std.bytes.eq(c.tx.view_of(), FAST)
            http.wrote(mut c, c.tx.len(), cfg, 0)
        }
        let elapsed = std.perf.now_ns() - begin
        if run > 0 {
            allocated += std.perf.heap_allocs() - allocs
            samples.push(elapsed / 200_000)
        }
    }
    samples.sort()
    let median = (samples[4] + samples[5]) / 2
    std.sys.Stdio.write_out("http.Conn ns/request min=${samples[0]} median=$median max=${samples[9]} allocs=$allocated\n")?
}
BLOOD
grep '^priv const SAMPLE:' "$root/bench/server/cost.blood" >> app/main.blood
grep '^priv const FAST:' "$root/bench/server/replies.blood" >> app/main.blood
"$root/tools/blood.sh" build reference.main --opt 3 -o "$root/bench/server/.blood/reference"
cd "$root"
tools/blood.sh build bench.server.main --opt 3 -o bench/server/.blood/server
tools/queue.sh sh -ec 'bench/server/.blood/reference && bench/server/.blood/server cost'
