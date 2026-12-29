#!/bin/sh
set -eu
umask 077
# macOS Apache is built on LibreSSL without TLS 1.3, and cannot read files on /Volumes.
case ${1:-1.2} in
    1.2) export K2_TLS_VERSION=1.2 ;;
    *) echo 'usage: bench/server/https.sh [1.2]' >&2; exit 2 ;;
esac
conf=$PWD/bench/server/httpd.conf
K2_TLS_DIR=$(mktemp -d "${TMPDIR:-/tmp}/bruno-tls.XXXXXX")
export K2_TLS_DIR
cd "$K2_TLS_DIR"
cp "$conf" httpd.conf
conf=$K2_TLS_DIR/httpd.conf
cleanup() {
    if [ -n "${pid:-}" ]; then
        kill "$pid" 2>/dev/null || :
        wait "$pid" || :
    fi
    rm -rf "$K2_TLS_DIR"
}
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
ssl=/opt/homebrew/bin/openssl
"$ssl" req -new -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 2 \
    -subj /CN=K2-Local-CA -addext basicConstraints=critical,CA:TRUE -addext keyUsage=critical,keyCertSign \
    -keyout ca.key -out ca.pem
"$ssl" req -new -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -subj /CN=localhost \
    -keyout server.key -out server.csr
cat > extensions <<'EXT'
basicConstraints=critical,CA:FALSE
subjectAltName=IP:127.0.0.1,DNS:localhost
extendedKeyUsage=serverAuth
keyUsage=critical,digitalSignature
EXT
"$ssl" x509 -req -in server.csr -CA ca.pem -CAkey ca.key -CAcreateserial \
    -days 1 -out server.pem -extfile extensions
mkdir www
printf '%s' '{"ok":true}' > www/fast
/usr/sbin/httpd -t -f "$conf"
echo "$K2_TLS_DIR/ca.pem"
/usr/sbin/httpd -f "$conf" -DFOREGROUND &
pid=$!
wait "$pid"
