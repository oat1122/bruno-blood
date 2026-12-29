def change($base; $repeat):
    if $base == null or $repeat == null then null
    else (($repeat.median / $base.median - 1) * 100)
    end;
if length != 2 or any(.[]; length != 6) then error("expected two sweeps") else
.[1] as $repeat | .[0] | map(
    . as $a |
    ($repeat | map(select(.endpoint==$a.endpoint and .threads==$a.threads and .connections==$a.connections))) as $matches |
    if ($matches|length) != 1 then error("mismatched sweeps") else
    $matches[0] as $b |
    {endpoint,threads,connections,
     percent_change:{rps:change(.rps;$b.rps),cpu_us:change(.cpu_us;$b.cpu_us),
         peak_bytes:change(.peak_bytes;$b.peak_bytes),p50_ms:change(.p50_ms;$b.p50_ms),
         p99_ms:change(.p99_ms;$b.p99_ms)}}
    end)
end
