#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?use tools/queue.sh}"
c=$1 threads=$2 first=$3 last=$4 a=$5 b=$6
"$oha" --no-tui --output-format quiet --http-version 1.1 --disable-compression -w -t 5s -z 1s -c 50 --worker-threads 1 "$url/fast"
for ((i=first;i<=last;i++)); do
    clients=("$a" "$b")
    if ((i % 2 == 0)); then clients=("$b" "$a"); fi
    for name in "${clients[@]}"; do
        workers=$threads
        if [[ $name == engine && $threads == 10 ]]; then workers=1; fi
        bash "$here/bench/trial.sh" "$name" "$workers" "$c" "$i"
    done
done
