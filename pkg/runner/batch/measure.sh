#!/bin/sh
set -eu
base=pkg/runner/batch/.blood
pid=
stop() {
    if [ -n "$pid" ]; then
        kill "$pid" 2>/dev/null || :
        wait "$pid" 2>/dev/null || :
        pid=
    fi
}
trap stop EXIT
trap 'exit 1' INT TERM HUP
control() {
    curl -fsS --noproxy '*' -X "$1" "http://127.0.0.1:18080/$2"
}
sample() {
    control POST reset >/dev/null
    data=$(/usr/bin/time -l "$base/client" "$1" 2>"$base/rss") || { cat "$base/rss" >&2; exit 1; }
    case "$data" in "$1 "*) ;; *) echo "unexpected measurement $data" >&2; exit 1 ;; esac
    rss=$(awk '/maximum resident set size/{print $1}' "$base/rss")
    count=$(control GET stats)
    [ "$count" = '{"count":1000,"order":[]}' ] && [ -n "$rss" ] || exit 1
    printf '%s %s rss_bytes=%s\n' "$delay" "$data" "$rss"
}
for delay in delayed immediate; do
    if [ "$delay" = delayed ]; then "$base/server" 4 &
    else "$base/server" 4 immediate &
    fi
    pid=$!
    sleep 0.4
    kill -0 "$pid"
    for i in 1 2 3 4 5; do
        if [ "$delay" = immediate ] && [ $((i % 2)) = 0 ]; then sample direct; fi
        sample batch
        if [ "$delay" = immediate ] && [ $((i % 2)) = 1 ]; then sample direct; fi
    done
    stop
done
