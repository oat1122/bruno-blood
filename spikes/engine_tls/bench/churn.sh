#!/bin/bash
# Rounds of 1,000 connects and cancels, to see whether anything grows: serve.sh churn.sh <design> [rounds]
# The rest after each round keeps macOS from running out of its 16,384 local ports.
set -uo pipefail
"$bin/tls" churn design="$1" rounds="${2:-16}" total=1000 conns=50 rest_ms=2200 path=/slow ca="$bin/ca.der" |
    jq -c --arg d "$1" '{design: $d} + .'
