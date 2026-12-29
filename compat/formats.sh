#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
# compat isn't a workspace member. Stage a private test workspace with only the reader's dependencies.
stage=$(mktemp -d "$PWD"/compat/.formats.XXXXXXXX)
trap 'rm -r "$stage"' EXIT
mkdir "$stage/pkg" "$stage/vendor"
cp -R pkg/model pkg/convert pkg/collection pkg/store "$stage/pkg/"
cp -R vendor/yaml "$stage/vendor/"
cp -R compat/formats "$stage/"
cp compat/formats/workspace.template "$stage/workspace.blood"
cd "$stage"
../../tools/blood.sh check formats
../../tools/blood.sh lint formats
../../tools/blood.sh test formats --engine native --show-output "$@"
