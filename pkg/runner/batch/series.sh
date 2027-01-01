#!/bin/sh
set -eu
base=pkg/runner/batch/.blood
one=
two=
stop() {
    for pid in $one $two; do
        kill "$pid" 2>/dev/null || :
        wait "$pid" 2>/dev/null || :
    done
    one=
    two=
}
trap stop EXIT
trap 'exit 1' INT TERM HUP
control() { curl -fsS --noproxy '*' -X "$1" "http://127.0.0.1:$2"; }
sample() {
    control POST 18080/reset >/dev/null
    data=$(/usr/bin/time -l "$base/${client}" "$1" "$delay" 2>"$base/rss") || { cat "$base/rss" >&2; exit 1; }
    case "$1" in
        steady|mixed|outlier) test "$(control GET 18099/stats)" = 1000 ;;
        *) test "$(control GET 18080/stats)" = '{"count":1000,"order":[]}' ;;
    esac
    rss=$(awk '/maximum resident set size/{print $1}' "$base/rss")
    printf '%s %s %s %s rss_bytes=%s\n' "$client" "$delay" "$1" "$data" "$rss"
}
for delay in 20 0; do
    if [ "$delay" = 20 ]; then "$base/server" 4 &
    else "$base/server" 4 immediate &
    fi
    one=$!
    "$base/delay" &
    two=$!
    sleep 0.5
    kill -0 "$one"
    kill -0 "$two"
    for trial in 1 2 3; do
        for kind in ${KINDS:-plain bearer mixed steady jar outlier}; do
            if [ "$kind" = outlier ] && [ "$delay" != 20 ]; then continue; fi
            for client in "$@"; do sample "$kind"; done
        done
    done
    stop
done
