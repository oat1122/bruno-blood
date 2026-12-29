#!/bin/bash
set -euo pipefail
here=spikes/engine/bench
if (( $# == 0 )); then set -- "$here"/results/c*-t*.jsonl; fi
echo '| Conns | Client | Workers | Runs | Req/s | CPU µs/req | Switches | Peak MB | p50 µs | p99 µs | Client cores | Server cores |'
echo '|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|'
for log do jq -sr --arg mode rows -f "$here/summary.jq" "$log"; done
echo
echo '| Conns | Ratio | Workers | Req/s | CPU/req | Peak | V8 |'
echo '|---:|---|---|---:|---:|---:|---|'
for log do jq -sr --arg mode ratios -f "$here/summary.jq" "$log"; done
echo
jq -cs 'map(select(.name=="engine" or .name=="oha")) | group_by(.name)[] |
    {client:.[0].name,runs:length,success:map(.success)|add,server:map(.server)|add} +
    (if .[0].name=="engine" then
        {warm:map(.hot)|add,allocs:map(.allocs)|add,errors:map(.errors)|add,
         timeouts:map(.timeouts)|add,cancelled:map(.cancelled)|add}
     else {} end) +
    {largestObservedBatchAt500:(map(select(.c==500)|.maxBatch)|max)}' "$@"
