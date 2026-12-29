#!/bin/bash
# Builds everything the measurements run: the spike, the launcher that paces oha, the server, and with
# `all` also the alternative and the server that answers twice.
set -uo pipefail
bad=0
build() { "$@" 2>&1 | tail -40 | cut -c1-400; [ "${PIPESTATUS[0]}" = 0 ] || bad=1; }
build tools/blood.sh build spike_engine_tls.main --opt 3 -o spikes/engine_tls/.blood/tls
build tools/blood.sh build spike_engine_tls.pace.main --opt 3 -o spikes/engine_tls/.blood/pace
[ -x bench/server/.blood/tls13 ] || build bench/server/tls13.sh build
if [ "${1:-}" = all ]; then
    [ -x spikes/engine_tls/.blood/double/bench/server/.blood/tls13 ] || build spikes/engine_tls/bench/double.sh
    build spikes/engine_tls/other/stage.sh build
fi
exit $bad
