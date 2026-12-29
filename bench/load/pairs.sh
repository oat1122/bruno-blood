#!/bin/bash
set -euo pipefail
: "${BRUNO_QUEUE_HELD:?}" "${server:?}"
c=$1 pairs=$2
oha=/Volumes/SSD1TB/caches/bench-rivals/dl-oha/oha
[[ $("$oha" --version) == "oha 1.17.0" ]]
args=(--no-tui --output-format json --http-version 1.1 --disable-compression -w -t 5s -z 3s --worker-threads 1)
fetch=(curl --noproxy '*' -fsS --max-time 5)
if [[ $protocol == tls ]]; then
    args+=(--cacert "$K2_TLS_DIR/ca.pem")
    fetch+=(--cacert "$K2_TLS_DIR/ca.pem")
    [[ $c == 50 ]]
fi
server_clock() {
    /bin/ps -p "$server" -o time= | awk -F: '{print $NF+60*$(NF-1)+(NF>2?3600*$(NF-2):0)}'
}
reset_count() { "${fetch[@]}" -X POST "$url/reset" >/dev/null; }
count() { "${fetch[@]}" "$url/stats" | jq -er .count; }

sample() {
    local client=$1 round=$2 usage before after total
    reset_count
    before=$(server_clock)
    if [[ $client == oha && $c == 500 ]]; then
        "$d/ramp" oha 500 1 > "$d/raw.json" 2> "$d/time" || { cat "$d/time" >&2; exit 1; }
        usage=$(jq -ce '{cpu_us:(.userUs+.sysUs),peak,maxBatch,batches}' "$d/time")
    else
        if [[ $client == engine ]]; then
            command_line=("$d/engine" "$c" "$protocol")
        else
            command_line=("$oha" "${args[@]}" -c "$c" "$url/fast")
        fi
        /usr/bin/time -l "${command_line[@]}" > "$d/raw.json" 2> "$d/time" || { cat "$d/time" >&2; exit 1; }
        usage=$(awk '/ real .* user .* sys/{cpu=$3+$5} /peak memory footprint/{peak=$1}
            END{if(!cpu || !peak) exit 1; printf "{\"cpu_us\":%.0f,\"peak\":%.0f}",cpu*1e6,peak}' "$d/time")
    fi
    after=$(server_clock)
    total=$(count)
    jq -ce --arg client "$client" --arg protocol "$protocol" --argjson round "$round" --argjson c "$c" \
        --argjson total "$total" --argjson usage "$usage" --argjson before "$before" --argjson after "$after" '
        if $client=="oha" then .statusCodeDistribution["200"] as $n |
            if .errorDistribution!={} or .summary.successRate!=1 or .summary.totalData!=11*$n or (.statusCodeDistribution|length)!=1
            then error({errors:.errorDistribution,status:.statusCodeDistribution}|tostring)
            else {success:$n,ns:(.summary.total*1e9)} end
        elif .errors!=0 or .cancelled!=0 or .dials!=$c or .measured<=0 or (.valid|not) or ($protocol=="http" and .allocs!=0)
        then error(tostring)
        else . end |
        if .success!=$total or $total<=0 or .ns<3e9 then error({client:.,server:$total}|tostring)
        else . + {$client,$protocol,$round,$c,server:$total,server_cores:(($after-$before)*1e9/.ns),
            rps:($total*1e9/.ns),cpu_us:($usage.cpu_us/$total),peak_mb:($usage.peak/1e6)}
            + ($usage|del(.cpu_us,.peak)) end' "$d/raw.json"
}

capacity() {
    reset_count
    local a b total
    if [[ $protocol == tls ]]; then
        "$oha" "${args[@]}" -c 25 "$url/fast" > "$d/a.json" & a=$!
        "$oha" "${args[@]}" -c 25 "$url/fast" > "$d/b.json" & b=$!
    else
        "$d/engine" "$((c / 2))" http > "$d/a.json" & a=$!
        if [[ $c == 500 ]]; then sleep .15; fi
        "$d/engine" "$((c / 2))" http > "$d/b.json" & b=$!
    fi
    wait "$a"
    wait "$b"
    total=$(count)
    jq -ces --argjson c "$c" --arg protocol "$protocol" --argjson total "$total" '
        map(if .summary then
            if .errorDistribution!={} or .summary.successRate!=1 or .summary.totalData!=11*.statusCodeDistribution["200"] then error(tostring)
            else {success:.statusCodeDistribution["200"],ns:(.summary.total*1e9)} end
        elif .errors!=0 or (.valid|not) then error(tostring) else . end) |
        if (map(.success)|add)!=$total then error(tostring)
        else {$protocol,$c,capacity_rps:($total*1e9/((map(.ns)|max)+(if $c==500 then 150000000 else 0 end))),server:$total} end' "$d/a.json" "$d/b.json"
}

if [[ $protocol == tls ]]; then
    "$oha" --no-tui --output-format json --http-version 1.1 --disable-compression -w -t 5s -z 1s --worker-threads 1 --cacert "$K2_TLS_DIR/ca.pem" -c 50 "$url/fast" > "$d/warm.json"
else
    "$d/engine" "$c" warm > "$d/warm.json"
fi
capacity
for ((round=1;round<=pairs;round++)); do
    if ((round%2)); then sample engine "$round"; sample oha "$round"
    else sample oha "$round"; sample engine "$round"; fi
done
