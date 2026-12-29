#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?use run.sh}"
../apache.sh &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; wait "$pid" || true' EXIT
for ((i=0; i<100; i++)); do
    sleep .1
    if ! kill -0 "$pid" 2>/dev/null; then
        if [[ -f httpd.log ]]; then tail -20 httpd.log; fi
        exit 1
    fi
    if /usr/bin/curl -q -fs --max-time 1 --noproxy '*' --cacert ca.pem https://127.0.0.1:54833/ok >ok; then
        cmp www/ok ok
        "$@"
        exit
    fi
done
tail -20 httpd.log
exit 1
