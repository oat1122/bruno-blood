#!/bin/bash
set -euo pipefail
umask 077
ssl=/opt/homebrew/bin/openssl
id="s1b-$RANDOM-$$"
echo "$id" > name
"$ssl" req -new -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -x509 -days 3 \
    -subj "/CN=$id-root" -keyout ca.key -out ca.pem -addext 'basicConstraints=critical,CA:true' \
    -addext 'keyUsage=critical,keyCertSign,cRLSign' 2>ca.log
"$ssl" x509 -in ca.pem -outform DER -out ca.der
for leaf in server expired client; do
    "$ssl" req -new -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes \
        -subj "/CN=$id-$leaf" -keyout "$leaf.key" -out "$leaf.csr" 2>"$leaf.log"
    ext=serverAuth
    dates=(-days 1)
    if [[ $leaf = expired ]]; then dates=(-not_before 20240101000000Z -not_after 20240102000000Z); fi
    if [[ $leaf = client ]]; then ext=clientAuth; fi
    printf 'basicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=%s\nsubjectAltName=IP:127.0.0.1\n' "$ext" > leaf.ext
    "$ssl" x509 -req -in "$leaf.csr" -CA ca.pem -CAkey ca.key -CAcreateserial "${dates[@]}" \
        -extfile leaf.ext -out "$leaf.pem" 2>>"$leaf.log"
done
"$ssl" x509 -in client.pem -outform DER -out client.der
"$ssl" pkcs12 -export -inkey client.key -in client.pem -out client.pfx -name "$id-client" -passout pass:fixture -legacy
