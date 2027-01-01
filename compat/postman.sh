#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
# compat isn't a workspace member. Stage a private test workspace with only the reader's dependencies.
stage=$(mktemp -d "$PWD"/compat/.postman.XXXXXXXX)
trap 'rm -r "$stage"' EXIT
. compat/postman/stage.sh
cp -R compat/postman "$stage/"
cd "$stage"
../../tools/blood.sh check postman
../../tools/blood.sh lint postman
../../tools/blood.sh test postman --engine native --show-output "$@"
