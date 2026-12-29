#!/bin/sh
# Compares `spike crypto` with OpenSSL, using a key made for this run only.
set -eu
bin=$1
ssl=${OPENSSL:-/opt/homebrew/bin/openssl}
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
key=30313233343536373839616263646566
printf 'bruno-blood s6 test message' > "$dir/msg"
hex() { xxd -p | tr -d '\n'; }

compare() {
    "$bin" crypto "$1" > "$dir/ours"
    {
        echo "md4 $("$ssl" dgst -provider legacy -provider default -md4 -binary "$dir/msg" | hex)"
        echo "md5 $("$ssl" dgst -md5 -binary "$dir/msg" | hex)"
        echo "sha256 $("$ssl" dgst -sha256 -binary "$dir/msg" | hex)"
        echo "hmac-sha256 $("$ssl" dgst -sha256 -mac HMAC -macopt "hexkey:$key" -binary "$dir/msg" | hex)"
        echo "rsa-sha256 $("$ssl" dgst -sha256 -sign "$1" "$dir/msg" | hex)"
        echo "rsa-sha1 $("$ssl" dgst -sha1 -sign "$1" "$dir/msg" | hex)"
        echo "aes-128-cbc $("$ssl" enc -aes-128-cbc -K "$key" -iv "$key" -in "$dir/msg" | hex)"
        echo "aes-128-cbc-opened $(hex < "$dir/msg")"
    } > "$dir/openssl"
    diff "$dir/ours" "$dir/openssl"
    echo "$2: $(wc -l < "$dir/ours" | tr -d ' ') values equal to $("$ssl" version | cut -d' ' -f1,2)"
}

"$ssl" genpkey -quiet -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "$dir/pkcs8.pem"
"$ssl" rsa -in "$dir/pkcs8.pem" -traditional -out "$dir/pkcs1.pem" 2> /dev/null
compare "$dir/pkcs8.pem" 'PRIVATE KEY (PKCS#8)'
compare "$dir/pkcs1.pem" 'RSA PRIVATE KEY (PKCS#1)'
