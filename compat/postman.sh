#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
# compat isn't a workspace member. Stage a private test workspace with only the reader's dependencies.
stage=$(mktemp -d "$PWD"/compat/.postman.XXXXXXXX)
trap 'rm -r "$stage"' EXIT
mkdir "$stage/pkg" "$stage/vendor"
cp -R pkg/model pkg/convert pkg/collection pkg/store "$stage/pkg/"
cp -R vendor/yaml "$stage/vendor/"
cp -R compat/postman "$stage/"
cp compat/postman/workspace.template "$stage/workspace.blood"
cd "$stage"
../../tools/blood.sh check postman
../../tools/blood.sh lint postman
../../tools/blood.sh test postman --engine native --show-output "$@"
