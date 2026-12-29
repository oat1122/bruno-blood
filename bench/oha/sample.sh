#!/bin/bash
set -euo pipefail
export LC_ALL=C
: "${mode:?}" "${tmp:?}" "${endpoint:?}"
url=$1 threads=$2 connections=$3 clients=$4 run=$5
oha=/Volumes/SSD1TB/caches/bench-rivals/dl-oha/oha
args=(--no-tui --output-format json --http-version 1.1 --disable-compression -w -t 5s -z 3s -c "$connections" --worker-threads "$threads")
if [[ $url == https:* ]]; then args+=(--cacert "${ca:?}"); fi
server_clock() {
    local ids=${server_pid:?}
    if [[ $endpoint == tls1.2 ]]; then
        ids=$ids,$(/usr/bin/pgrep -P "$server_pid" | paste -sd, -)
    fi
    /bin/ps -p "$ids" -o pid=,time= | sort -n
}
if [[ $mode == full && $clients == 1 ]]; then server_clock > "$tmp/before"; fi
for ((i=1; i<=clients; i++)); do
    if [[ $mode == full ]]; then
        /usr/bin/time -l "$oha" "${args[@]}" "$url" > "$tmp/$i.json" 2> "$tmp/$i.time" &
    else
        "$oha" "${args[@]}" "$url" > "$tmp/$i.json" 2> "$tmp/$i.time" &
    fi
    pids[i]=$!
done
for ((i=1; i<=clients; i++)); do
    wait "${pids[i]}" || { cat "$tmp/$i.time" >&2; exit 1; }
    cpu=null peak=null server=null
    if [[ $mode == full ]]; then
        if (( clients == 1 )); then
            server_clock > "$tmp/after"
            server=$(awk '
                { n=split($2,a,":"); seconds=a[n]+60*a[n-1]+(n>2 ? 3600*a[n-2] : 0) }
                NR==FNR {pid[FNR]=$1; total-=seconds; count++; next}
                {if ($1!=pid[FNR]) changed=1; total+=seconds}
                END {if (changed || FNR!=count || !count || total<0) print "null"; else print total}
            ' "$tmp/before" "$tmp/after")
        fi
        cpu=$(awk '/ real .* user .* sys/ {print $3+$5}' "$tmp/$i.time")
        peak=$(awk '/peak memory footprint/ {print $1}' "$tmp/$i.time")
        if [[ -z $cpu || -z $peak ]]; then cat "$tmp/$i.time" >&2; exit 1; fi
    fi
    jq -ce --argjson cpu "$cpu" --argjson peak "$peak" --argjson client "$i" \
        --argjson clients "$clients" --argjson threads "$threads" --argjson c "$connections" \
        --argjson run "$run" --argjson server "$server" --arg endpoint "$endpoint" '
        .statusCodeDistribution["200"] as $n |
        if .errorDistribution != {} or .summary.successRate != 1 or ($n // 0) <= 0 or
            .summary.totalData != 11 * $n or (.statusCodeDistribution | length) != 1
        then error({errors:.errorDistribution,status:.statusCodeDistribution,summary:.summary}|tostring)
        else { $endpoint, $run, $threads, $c, $clients, $client, success:$n, seconds:.summary.total,
          rps:($n/.summary.total), cpu_us:(if $cpu then $cpu*1e6/$n else null end),
          peak_bytes:$peak, p50_ms:(.latencyPercentiles.p50*1000),p99_ms:(.latencyPercentiles.p99*1000) }
          + (if $cpu then {client_cores:($cpu/.summary.total),
              server_cores:(if $server then $server/.summary.total else null end)} else {} end)
        end' "$tmp/$i.json"
done
