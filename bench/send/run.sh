#!/bin/bash
# V5, what a send costs, against servers of its own. From the workspace root: bench/send/run.sh [CASE], or check, or lint.
# A run of every case is kept in bench/results/send.txt.
# Staged with a manifest of its own like bench/server/tls13.sh, so the other benches do not link Network and Security.
set -euo pipefail
root=$PWD
base=$root/bench/send
tls13=$root/bench/server/.blood/tls13

if [ -z "${BRUNO_QUEUE_HELD:-}" ]; then
    mkdir -p "$base/.blood"
    dir=$(mktemp -d "$base/.blood/stage.XXXXXX")
    trap 'rm -rf "$dir"' EXIT
    trap 'exit 1' INT TERM HUP
    mkdir -p "$dir/bench/send" "$dir/pkg" "$dir/vendor"
    cp -R pkg/model pkg/net pkg/request pkg/mac pkg/store "$dir/pkg/"
    cp -R vendor/brotli "$dir/vendor/"
    for file in "$base"/*.blood.in; do cp "$file" "$dir/bench/send/$(basename "$file" .in)"; done
    cat > "$dir/workspace.blood" <<'WORKSPACE'
Workspace {
    members: ["bench", "pkg/*", "vendor/*"]
    toolchain: "0.0.26"
}
WORKSPACE
    cat > "$dir/bench/package.blood" <<'MANIFEST'
Package {
    name: "bench"
    ffi: Ffi {}
    deps: [Dep { name: "model" }, Dep { name: "net" }, Dep { name: "request" }, Dep { name: "mac", allow_ffi: true }]
}
MANIFEST
    case ${1:-} in check | lint)
        cd "$dir"
        "$root/tools/blood.sh" "$1" bench
        exit ;;
    esac
    (cd "$dir" && "$root/tools/blood.sh" build bench.send.main --opt 3 -o "$base/.blood/send")
    [ -x "$tls13" ] || bench/server/tls13.sh build
    tools/queue.sh alone "$base/run.sh" "$@" > "$dir/out" || { cat "$dir/out"; exit 1; }
    cat "$dir/out"
    [ $# -gt 0 ] || cp "$dir/out" bench/results/send.txt
    exit
fi

umask 077
K2_TLS_DIR=$(mktemp -d "${TMPDIR:-/tmp}/bruno-tls.XXXXXX")
export K2_TLS_DIR
server=
cleanup() {
    if [ -n "$server" ]; then
        kill "$server" 2>/dev/null || :
        wait "$server" 2>/dev/null || :
    fi
    rm -rf "$K2_TLS_DIR"
}
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
sh bench/server/certificates.sh >/dev/null 2>&1
for i in $(seq 0 31); do cp "$K2_TLS_DIR/ca.pem" "$K2_TLS_DIR/ca$i.pem"; done
"$tls13" 1 immediate >/dev/null &
server=$!
sleep 1
date -u
sw_vers
/usr/sbin/sysctl machdep.cpu.brand_string hw.ncpu hw.memsize
echo "bench/send/run.sh $*"
echo "median and p95 in us of 10 rounds, the server's part included; in brackets the best and the worst round"
uptime
# Nobody else can compile meanwhile, so it must not hang.
/usr/bin/time -l perl -e 'alarm shift; exec @ARGV' 150 "$base/.blood/send" "$K2_TLS_DIR" "$@" 2>&1 | grep -E ' \| |peak memory'

micro() { awk '{print $1 * 1000000}' | sort -n | awk '{a[NR] = $1} END {print "median " a[int((NR + 1) / 2)] " p95 " a[int(NR * 0.95)] ", " NR " sends"}'; }
fetch() { curl -s --noproxy '*' --cacert "$K2_TLS_DIR/ca.pem" -w '%{num_connects} %{time_total}\n' "$@"; }
for _ in $(seq 300); do printf 'url = "https://127.0.0.1:18444/fast"\noutput = "/dev/null"\n'; done > "$K2_TLS_DIR/urls"
echo "curl, https, same connection | $(fetch -K "$K2_TLS_DIR/urls" | sed -n 's/^0 //p' | micro)"
echo "curl, https, new connection | $(for _ in $(seq 60); do fetch -o /dev/null https://127.0.0.1:18444/fast; done | sed 's/^1 //' | micro)"
uptime
