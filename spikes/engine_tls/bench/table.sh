#!/bin/bash
# Medians and ranges of a results file, then V9 for every row of ours: bench/table.sh <results.jsonl>
# V9: req/s at least 80% of oha's, CPU per request and peak memory at most 1.5 times. Judged twice: over
# the whole run with opening the connections in it, as S7 did and as oha counts, and over the measured
# part alone. Worker processes start that part 1.2 s after launch (warm_ms in bench/variants).
set -euo pipefail
jq -rs '
    def med: sort | if length % 2 == 1 then .[length / 2 | floor] else (.[length / 2 - 1] + .[length / 2]) / 2 end;
    def cut: . * 100 | round / 100;
    def spread: "\(med | cut) (\(min | cut)-\(max | cut))";
    def rate_of_all: if .kind == "oha" then .rps else
        .success / ((if .procs > 1 then 1.2 else .setup_ms / 1000 end) + .hot / .rps) | floor end;
    [group_by(.name)[] | . as $all | map(select(.valid)) | select(length > 0) |
        {name: .[0].name, kind: .[0].kind, workers: (.[0].threads * .[0].procs), n: "\(length)/\($all | length)",
         mb: (map(.peak_mb) | med),
         whole: {rps: (map(rate_of_all) | med), cpu: (map(.whole_cpu_us) | med)},
         steady: {rps: (map(.rps) | med), cpu: (map(.cpu_us) | med)},
         line: [(map(.rps) | spread), (map(.cpu_us) | spread), (map(rate_of_all) | med | cut), (map(.whole_cpu_us) | med | cut),
                (map(.switches) | med | cut), (map(.peak_mb) | spread), (map(.p50_us) | med), (map(.p99_us) | med),
                (map(.setup_ms // 0) | med), (map(.server_cores) | med | cut)]}] as $rows |
    ($rows | map(select(.kind == "oha") | {workers, mb, rps: .steady.rps, cpu: .steady.cpu})) as $oha |
    ({rps: ($oha | map(.rps) | max), cpu: ($oha | map(.cpu) | min), mb: ($oha | map(.mb) | min)}) as $best |
    def against($ours; $mb; $o): if $o == null then "-" else
        "\($ours.rps / $o.rps * 100 | round)% \($ours.cpu / $o.cpu | cut)x \($mb / $o.mb | cut)x" +
        (if $ours.rps >= 0.8 * $o.rps and $ours.cpu <= 1.5 * $o.cpu and $mb <= 1.5 * $o.mb then " pass" else " FAIL" end) end;
    def judged($part): $rows[] | select(.kind != "oha") | . as $r |
        [.name, against(.[$part]; .mb; $oha | map(select(.workers == $r.workers)) | first),
         against(.[$part]; .mb; $oha | map(select(.workers == 1)) | first), against(.[$part]; .mb; $best)] | @tsv;
    (["name", "valid", "req/s", "cpu_us", "whole_rps", "whole_cpu", "switches", "peak_mb", "p50_us", "p99_us", "setup_ms", "server"] | @tsv),
    ($rows[] | [.name, .n] + .line | @tsv), " ",
    (["V9, whole run", "same workers", "oha-1", "best req/s and best CPU of any oha"] | @tsv), judged("whole"), " ",
    (["V9, measured part", "same workers", "oha-1", "best req/s and best CPU of any oha"] | @tsv), judged("steady")
' "$1" | column -t -s $'\t'
