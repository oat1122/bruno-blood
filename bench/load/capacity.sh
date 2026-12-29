#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?}"
for c in 50 500; do
    curl --noproxy '*' -fsS -X POST "$url/reset" > /dev/null
    /bin/ps -M -p "$server" -o time= > "$d/before"
    /usr/bin/time -l "$d/engine" "$c" http > "$d/probe.json" 2> "$d/timing"
    /bin/ps -M -p "$server" -o time= > "$d/after"
    count=$(curl --noproxy '*' -fsS "$url/stats" | jq -er .count)
    cpu=$(awk '/ real .* user .* sys/ {print $3+$5}' "$d/timing")
    busiest=$(awk '
        FNR==1 {next}
        {seconds=0; found=0; for(i=1;i<=NF && found<2;i++) if($i ~ /^[0-9]+:[0-9]+[.][0-9]+$/) {
            split($i, part, ":"); seconds+=part[1]*60+part[2]; found++
        }}
        found!=2 {exit 1}
        NR==FNR {before[FNR]=seconds;next}
        {dt=seconds-before[FNR]; if(dt>max)max=dt}
        END{if(max<=0 || max>3.1) exit 1; print max}' "$d/before" "$d/after")
    jq -ce --argjson workers "${SERVER_WORKERS:-4}" --argjson c "$c" --argjson count "$count" \
        --argjson busiest "$busiest" --argjson cpu "$cpu" '
        if .errors!=0 or .cancelled!=0 or .dials!=$c or .success!=$count or (.valid|not) or .allocs!=0 then error(tostring)
        else {$workers,$c,server:$count,rps:($count*1e9/.ns),client_cores:($cpu*1e9/.ns),busiest_server_thread:($busiest*1e9/.ns)} end' "$d/probe.json"
done
