#!/bin/sh
set -eu
umask 077
# macOS Apache is built on LibreSSL without TLS 1.3, and cannot read files on /Volumes.
case ${1:-1.2} in
    1.2) export K2_TLS_VERSION=1.2 ;;
    1.3) export K2_TLS_VERSION=1.3 ;;
    *) echo 'usage: bench/server/https.sh [1.2|1.3 [workers] [immediate]]' >&2; exit 2 ;;
esac
base=$PWD/bench/server
K2_TLS_DIR=$(mktemp -d "${TMPDIR:-/tmp}/bruno-tls.XXXXXX")
export K2_TLS_DIR
pid=
cleanup() {
    if [ -n "${pid:-}" ]; then
        kill "$pid" 2>/dev/null || :
        wait "$pid" || :
    fi
    rm -rf "$K2_TLS_DIR"
}
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
cd "$K2_TLS_DIR"
sh "$base/certificates.sh"
if [ "$K2_TLS_VERSION" = 1.3 ]; then
    shift
    "$base/.blood/tls13" "$@" &
    pid=$!
    echo "$pid" > server.pid
    echo "$K2_TLS_DIR/ca.pem"
    wait "$pid"
    exit
fi
cp "$base/httpd.conf" httpd.conf
conf=$K2_TLS_DIR/httpd.conf
mkdir www
printf '%s' '{"ok":true}' > www/fast
/usr/sbin/httpd -t -f "$conf"
echo "$K2_TLS_DIR/ca.pem"
/usr/sbin/httpd -f "$conf" -DFOREGROUND &
pid=$!
wait "$pid"
