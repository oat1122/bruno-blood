#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
stage=$(mktemp -d "$PWD"/compat/.insomnia.XXXXXXXX)
trap 'rm -r "$stage"' EXIT
. compat/postman/stage.sh
mkdir "$stage/postman"
for file in body lines ours sign_in theirs package; do cp "compat/postman/$file.blood" "$stage/postman/"; done
cp compat/insomnia/*.blood compat/insomnia/differences.md "$stage/postman/"
cd "$stage"
../../tools/blood.sh check postman
../../tools/blood.sh lint postman
../../tools/blood.sh test postman --engine native --show-output "$@"
