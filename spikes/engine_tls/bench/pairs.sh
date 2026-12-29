#!/bin/bash
# Every variant once, each checked against the server's own counter; even rounds go through the list
# backwards. usage: CONNS=50 ROUND=1 serve.sh pairs.sh <variants file> <results.jsonl>
# a variant is "<name> tls <key=value...>", "<name> blood <key=value...>" or "<name> oha <workers>"
set -uo pipefail
seconds=${SECONDS_PER_RUN:-3}
conns=${CONNS:-50}
round=${ROUND:-1}
busy() { ps -o time= -p "$server" | awk -F'[:.]' '{ print ($1 * 6000 + $2 * 100 + $3) * 10 }'; }
served() { curl -s --noproxy '*' --cacert "$ca" "$url/stats" | jq .count; }
reset() { curl -s --noproxy '*' -X POST --cacert "$ca" "$url/reset" > /dev/null; }
now() { perl -MTime::HiRes=time -e 'printf "%d", time * 1000'; }

# cpu_us is the measured part; whole_cpu_us the whole process and its workers, as for oha.
ours() {
    program=$1; shift
    "$bin/pace" 0 "$bin/$program" load "$@" conns="$conns" seconds="$seconds" ca="$bin/ca.der" pem="$ca" > "$bin/run" 2> "$bin/cost"
    code=$?
    grep -v '^{"cpu"' "$bin/cost" >> "$bin/err"
    jq -c --argjson t "$(grep '^{"cpu"' "$bin/cost")" '. + {
        whole_cpu_us: (if .success > 0 then $t.cpu / .success * 100 | round / 100 else null end),
        peak_mb: (((.peak_mb // 0) + (if .procs > 1 then $t.peak / 1048576 else 0 end)) * 10 | round / 10)}' "$bin/run"
    return $code
}

theirs() {
    "$bin/pace" "$conns" "$oha" --no-tui --output-format json --http-version 1.1 --disable-compression -w -t 5s \
        -z "${seconds}s" -c "$conns" --worker-threads "$1" --cacert "$ca" "$url/fast" > "$bin/run" 2> "$bin/cost" || return 1
    jq -c --argjson t "$(tail -1 "$bin/cost")" --argjson c "$conns" --argjson w "$1" '
        (.statusCodeDistribution["200"] // 0) as $n | ($t.cpu / $n * 100 | round / 100) as $cpu |
        {conns: $c, threads: $w, procs: 1, success: $n, dials: $c,
         errors: (([.errorDistribution[]?] | add // 0) + ([.statusCodeDistribution | to_entries[] | select(.key != "200") | .value] | add // 0)),
         rps: (.summary.requestsPerSec | floor), p50_us: (.latencyPercentiles.p50 * 1e6 | floor),
         p99_us: (.latencyPercentiles.p99 * 1e6 | floor), cpu_us: $cpu, whole_cpu_us: $cpu,
         switches: ($t.switches / $n * 100 | round / 100), peak_mb: ($t.peak / 1048576 * 10 | round / 10),
         largest_batch: $t.largest_batch}' "$bin/run"
}

grep -v '^#' "$1" | if ((round % 2)); then cat; else tail -r; fi | while read -r name kind args; do
    [[ -z $name ]] && continue
    # ten oha workers open sockets faster than the launcher can hold them back to 100 at a time
    [[ $kind == oha && $args -gt 3 && $conns -gt 100 ]] && continue
    reset
    before=$(busy); begin=$(now)
    # shellcheck disable=SC2086
    if [[ $kind == oha ]]; then line=$(theirs $args); else line=$(ours $kind $args); fi < /dev/null
    code=$?
    end=$(now); after=$(busy)
    jq -c --arg name "$name" --arg kind "$kind" --argjson code $code --argjson served "$(served)" --argjson round "$round" \
        --argjson cores "$(((after - before) * 100 / (end - begin)))" '
        {name: $name, kind: $kind, round: $round, exit: $code, served: $served, server_cores: ($cores / 100)} + . |
        .valid = ($code == 0 and .served == .success and .errors == 0 and .dials == .conns and (.own_allocs // 0) == 0)' \
        <<< "${line:-{\}}" | tee -a "$2"
done
