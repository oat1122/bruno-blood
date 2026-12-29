#!/bin/bash
# Where the time of a request goes: samples Apple's connection thread and splits it by part, then
# counts every malloc and free of the process, Apple's included: serve.sh where.sh <design>...
set -uo pipefail
for d in "$@"; do
    echo "design $d"
    "$bin/tls" load conns=50 seconds=3 design="$d" ca="$bin/ca.der" > "$bin/where.json" & run=$!
    sleep 0.6
    /usr/bin/sample $run 2 1 -file "$bin/where-$d.sample" > "$bin/where.log" 2>&1
    wait $run
    jq -c '{success, errors, rps, cpu_us, sys_us, syscalls, instructions}' "$bin/where.json"
    python3 -I "$here/bench/where.py" "$bin/where-$d.sample"
    "$bin/tls" load conns=50 seconds=1 design="$d" ca="$bin/ca.der" mallocs=1 2>&1 > "$bin/where.json"
    jq -c '{success, errors, own_allocs}' "$bin/where.json"
done
