#!/bin/bash
set -euo pipefail
mkdir -p bench/dataset/.blood
bin=bench/dataset/.blood/dataset
tools/blood.sh build bench.dataset.main --opt 3 -o "$bin"
tmp=$(mktemp -d "$PWD/bench/dataset/.blood/check.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
for kind in nested slow realistic; do
    dir=$tmp/$kind
    "$bin" "$kind" "$dir"
    jq -e '.version=="1" and .type=="collection"' "$dir/bruno.json" >/dev/null
    total=1000
    if [[ $kind == nested ]]; then total=5000; fi
    find "$dir" -name '[0-9]*.bru' -print0 | xargs -0 awk -f bench/dataset/blocks.awk > "$tmp/checked"
    [[ $(wc -l < "$tmp/checked") -eq $total ]]
    echo "ok: $kind $total request files"
done
