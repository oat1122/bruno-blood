#!/bin/bash
# Whether each request reaches the server exactly once, whatever happens to it: serve.sh correct.sh
# Compares the server's own counter with the requests handed over and the answers counted. Every rule
# also asks for the thing it is about to have happened, so that none can hold because nothing did.
set -uo pipefail
served() { curl -s --noproxy '*' --cacert "$ca" "$url/stats" | jq .count; }
reset() { curl -s --noproxy '*' -X POST --cacert "$ca" "$url/reset" > /dev/null; }
one() {
    name=$1 rule=$2; shift 2
    reset
    line=$("$bin/tls" load "$@" ca="$bin/ca.der" 2>> "$bin/err"); code=$?
    sleep 0.2
    jq -c --arg name "$name" --argjson code $code --argjson served "$(served)" '
        . + {served: $served} |
        {name: $name, right: ('"$rule"' and .unclean == 0 and .own_allocs == 0), exit: $code, success, served, sends, dials,
         errors, timeouts, cancelled, unasked, checked, refused}' <<< "$line"
}
all='.success >= .dials and .served == .success and .served == .sends and .errors == 0'
cut='.sends > .success and .served > .success and .served <= .sends and .sends <= .success + .cancelled and .errors == 0'
refused='.success == 0 and .served == 0 and .sends == 0 and .refused == .dials and .checked == 0 and .dials == 20'
for d in ring inline own; do
    one "slow server, design $d" "$all" conns=50 seconds=2 path=/slow design=$d
    # four at a time, so that opening a connection leaves time to send before the limit strikes
    one "answers too late, design $d" '.success == 0 and .sends == 40 and .served == 40 and .timeouts == 40 and .dials == 40' \
        conns=40 batch=4 seconds=1 path=/slow timeout_ms=15 design=$d
    one "stopped in the middle, design $d" "$cut" conns=50 seconds=5 stop_ms=700 design=$d
    one "stopped while slow, design $d" "$cut" conns=50 seconds=5 stop_ms=700 path=/slow design=$d
    one "certificate not trusted, design $d" "$refused" conns=20 seconds=1 ca= design=$d
    one "certificate for another name, design $d" "$refused" conns=20 seconds=1 host=other.localhost design=$d
    one "nobody listens, design $d" '.success == 0 and .sends == 0 and .errors == 20 and .dials == 20 and .timeouts == 0' conns=20 seconds=1 port=18445 design=$d
    one "50 MB answers, design $d" "$all"' and .success == 12' conns=4 seconds=2 path=/big length=50000000 per=3 design=$d
    one "one request per connection, design $d" "$all"' and .success == 96 and .checked == 96' conns=96 seconds=1 per=1 design=$d
done
