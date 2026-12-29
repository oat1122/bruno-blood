#!/bin/bash
set -eu
cd "$(dirname "$0")"
src=/Volumes/SSD1TB/caches/blood-src/v0.0.26/pkg
mkdir -p local/objc out
cp "$src"/objc/{package,objc,block}.blood local/objc/
