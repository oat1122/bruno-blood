#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
stage=$(mktemp -d "$PWD"/compat/.openapi.XXXXXXXX)
trap 'rm -r "$stage"' EXIT
. compat/postman/stage.sh
mkdir "$stage/postman"
for file in body lines ours sign_in theirs package; do cp "compat/postman/$file.blood" "$stage/postman/"; done
cp compat/openapi/*.blood compat/openapi/differences.md "$stage/postman/"
cp compat/openapi/options.template "$stage/pkg/convert/openapi/read/recorded.blood"
cd "$stage"
../../tools/blood.sh check postman
../../tools/blood.sh lint postman
../../tools/blood.sh test postman --engine native --show-output "$@"
