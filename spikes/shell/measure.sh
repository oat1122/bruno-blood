#!/bin/sh
set -eu
bin=spikes/shell/.blood/shell
"$bin" frames
"$bin" start
i=1
while [ "$i" -le 10 ]; do
    "$bin" start
    i=$((i+1))
done
"$bin" transfer
"$bin" cancel
"$bin" idle
