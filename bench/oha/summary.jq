def bounds:
    sort | length as $n |
    if .[0] == null then null
    else {min:.[0], median:((.[($n/2|floor)] + .[(($n-1)/2|floor)])/2), max:.[-1]}
    end;
group_by(.endpoint,.threads,.c,.clients) | map(
    if length != 10 or (map(.run) | unique | length) != 10 then error("expected 10 runs") else
    .[0] as $s |
    {endpoint:$s.endpoint, threads:$s.threads, connections:$s.c,
     rps:(map(.rps)|bounds), cpu_us:(map(.cpu_us)|bounds), peak_bytes:(map(.peak_bytes)|bounds),
     p50_ms:(map(.p50_ms)|bounds), p99_ms:(map(.p99_ms)|bounds)}
     + (if $s.cpu_us then {client_cores:(map(.client_cores)|bounds),
          server_cores:(map(.server_cores)|bounds)} else {} end)
    end)
