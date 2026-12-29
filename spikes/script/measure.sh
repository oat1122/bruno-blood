#!/bin/sh
# Usage: tools/queue.sh spikes/script/measure.sh <part>. Each part holds the machine under a minute.
cd "$(dirname "$0")/../.."
peak() { /usr/bin/time -l "$@" 2>&1 | awk '/peak memory footprint/ {printf "peak %.1f MB\n", $1/1048576; next} /^(held|lua|doc|text)/'; }
case "$1" in
speed) uptime; build/spike_lua bench 2000; echo "-- patched"; build/spike_fork bench 2000 ;;
reuse) build/spike_lua reuse 500 ;;
threads) build/spike_lua threads 1; build/spike_lua threads 4; build/spike_lua threads 8; echo "-- patched"; build/spike_fork threads 8 ;;
spin) build/spike_lua spin; echo "-- patched"; build/spike_fork spin; build/spike_lua spin; build/spike_fork spin ;;
cancel) build/spike_fork cancel ;;
memory) for n in 1 1001 2001; do peak build/spike_lua hold $n; done ;;
json) build/spike_lua json 100000; build/spike_lua json 1000000
      for k in text doc lua standard; do peak build/spike_lua once 1000000 $k; done ;;
esac
