#!/bin/bash
# How long N connections take to open, handshake and answer twice, in every arrangement public API
# offers: serve.sh setup.sh [results.jsonl]. CONNS picks the sizes, ONLY the names by a pattern: at 500
# connections every row with one context takes 8 s.
set -uo pipefail
out=${1:-$bin/setup.jsonl}
one() {
    name=$1; shift
    [[ $name =~ ${ONLY:-.} ]] || return 0
    "$bin/tls" load "$@" seconds=0 ca="$bin/ca.der" |
        jq -c --arg name "$name" '{name: $name, conns, setup_ms, verify_us, checked, errors, peak_mb}' | tee -a "$out"
}
for n in ${CONNS:-50 100 200 500}; do
    one "one context" conns="$n" group=0
    for batch in 10 25 50; do one "one context, $batch at a time" conns="$n" group=0 batch=$batch; done
    one "one context, 10 lanes" conns="$n" group=0 threads=10 one_context=1
    one "one context, 2 host names" conns="$n" threads=2 one_context=1 names=127.0.0.1,localhost
    for lanes in 2 5 10; do one "$lanes lanes, a context each" conns="$n" group=0 threads=$lanes; done
    one "2 processes" conns="$n" group=0 procs=2 warm_ms=3000
    for group in 100 50 25; do one "a context per $group" conns="$n" group=$group; done
    for d in ring own; do
        one "$d, one context" conns="$n" group=0 design=$d
        one "$d, a context per 50" conns="$n" design=$d
    done
done
