#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?use run.sh}"
ssl=/opt/homebrew/bin/openssl
client=../out/client
port=127.0.0.1:54832
pid=
stop() {
    if [[ -n $pid ]]; then
        kill "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
        pid=
    fi
}
trap stop EXIT

serve() {
    local cert=$1
    shift
    "$ssl" s_server -accept "$port" -cert "$cert.pem" -key "$cert.key" "$@" >rx 2>errors &
    pid=$!
    sleep 0.15
    if ! kill -0 "$pid" 2>/dev/null; then cat errors; exit 1; fi
}

request() {
    local mode=$1
    shift
    serve server -www "$@"
    if ! "$client" "$mode"; then tail -12 errors; return 1; fi
    stop
}

inspect_request() {
    local mode=$1
    (sleep .45; printf 'HTTP/1.0 200 ok\r\nContent-Length: 0\r\n\r\n'; sleep .15) |
        "$ssl" s_server -quiet -accept "$port" -tls1_3 -cert "$2.pem" -key "$2.key" -naccept 1 >rx 2>errors &
    pid=$!
    sleep .15
    "$client" "$mode"
    for ((i=0; i<50; i++)); do
        if ! kill -0 "$pid" 2>/dev/null; then break; fi
        sleep .02
    done
    stop
    if [[ $mode == anchor ]]; then
        printf 'GET / HTTP/1.1\r\nHost: 127.0.0.1:54832\r\nConnection: close\r\n\r\n' >control
        cmp control rx
        echo "anchor decrypted_request_bytes=$(wc -c <rx | tr -d ' ')"
        return
    fi
    grep -q 'SSL alert number 46' errors
    test ! -s rx
    echo "$mode server_alert=46 decrypted_request_bytes=$(wc -c <rx | tr -d ' ')"
}

absent() {
    local label rc=0 keyrc=0
    label="$(cat name)-client"
    /usr/bin/security find-certificate -c "$label" > /dev/null 2>cert-query || rc=$?
    /usr/bin/security find-key -l "$label" > /dev/null 2>key-query || keyrc=$?
    grep -q 'specified item could not be found' cert-query
    grep -q 'specified item could not be found' key-query
    test "$rc" = 44
    test "$keyrc" = 1
    "$client" keycheck
    echo "keychain $1 fixture certificate=absent key_label=absent"
}

slow() {
    sleep 3 | "$ssl" s_server -quiet -accept "$port" -tls1_3 -cert server.pem -key server.key -naccept 1 \
        2>errors | (sleep .8; cat >slow.rx) &
    pid=$!
    sleep .2
    if ! "$client" slow; then cat errors; return 1; fi
    wait "$pid" || { cat errors; return 1; }
    pid=
    local n count
    n=$(wc -c <slow.rx | tr -d ' ')
    count=$(LC_ALL=C grep -ao 'POST /once HTTP/1.1' slow.rx | wc -l | tr -d ' ')
    echo "slow server requests=$count bytes=$n"
    test "$count" = 1
    test "$n" -eq $((8388608 + $(printf 'POST /once HTTP/1.1\r\nHost: 127.0.0.1\r\nContent-Length: 8388608\r\n\r\n' | wc -c)))
}

exchange() {
    local status=$1 rc=0 bytes header
    (sleep .45; printf 'HTTP/1.1 %s Fixture\r\n\r\n' "$status"; sleep .65) |
        /usr/bin/nc -n -l 127.0.0.1 54834 >wire &
    pid=$!
    sleep .15
    "$client" proxy || rc=$?
    stop
    test "$rc" = 1
    printf 'CONNECT 127.0.0.1:54832 HTTP/1.1\r\nHost: 127.0.0.1:54832\r\n\r\n' >expected
    header=$(wc -c <expected | tr -d ' ')
    head -c "$header" wire | cmp expected -
    bytes=$(wc -c <wire | tr -d ' ')
    if [[ $status == 200 ]]; then
        test "$(od -An -tx1 -j "$header" -N2 wire | tr -d ' ')" = 1603
        test "$(od -An -tx1 -j "$((header + 5))" -N1 wire | tr -d ' ')" = 01
        echo "CONNECT $status followed by TLS ClientHello"
    else
        test "$bytes" = "$header"
        echo "CONNECT $status no TLS bytes"
    fi
}

case "$1" in
    functional)
        "$client" 2>&1 | tee blocks.log
        grep -qx 'T1a TLS block called options=true' blocks.log
        grep -qx 'T1a TCP block called options=true' blocks.log
        request tls12 -tls1_2
        request tls13 -tls1_3
        inspect_request unknown server
        request anchor -tls1_3
        inspect_request anchor server
        inspect_request wrong server
        inspect_request expired expired
        request no-id -tls1_3 -Verify 1 -verify_return_error -CAfile ca.pem
        grep -q 'peer did not return a certificate' errors
        absent before
        request mtls -tls1_3 -Verify 1 -verify_return_error -CAfile ca.pem
        grep -q "depth=0 CN=$(cat name)-client" errors
        echo 'server verified fixture client at depth=0'
        absent after
        request adapter -tls1_3
        request h2 -tls1_3 -alpn h2
        slow
        ;;
    slow) slow ;;
    transport)
        serve server -www
        "$client" transport
        stop
        serve server -www -tls1_2
        "$client" transport
        stop
        serve server -www -tls1_3
        rc=0
        "$client" transport || rc=$?
        stop
        echo "TLS1.3-only SecureTransport exit=$rc"
        if [[ $rc != 0 ]]; then
            test "$rc" = 1
            grep -Ei 'unsupported protocol|wrong version|version too low|protocol version' errors
        fi
        ;;
    connect|native)
        /usr/bin/nc -nd -l 127.0.0.1 54834 >connect.log &
        pid=$!
        sleep .2
        rc=0
        mode=proxy
        if [[ $1 == native ]]; then mode=native; fi
        "$client" "$mode" || rc=$?
        stop
        test "$rc" = 1
        wc -c connect.log
        tr -d '\r' <connect.log | grep -E '^CONNECT 127\.0\.0\.1:54832 HTTP/1\.[01]$'
        exchange 407
        exchange 200
        ;;
    cancel)
        request cancel -tls1_3
        ;;
    proxy)
        request proxy -tls1_3
        sleep .3
        grep -E '^CONNECT 127\.0\.0\.1:54832 HTTP/1\.[01] 200$' proxy.log
        ;;
    *) exit 2 ;;
esac
