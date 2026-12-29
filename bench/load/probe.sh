#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?}"
for n in 2 4 6 6 4 2; do
    SERVER_WORKERS=$n bash bench/load/server.sh http bash bench/load/capacity.sh
done
