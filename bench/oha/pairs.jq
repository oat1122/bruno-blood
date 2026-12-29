group_by(.threads,.c,.run) | map(
    if length != 2 or (map(.client)|sort) != [1,2] then error("missing peer")
    else {threads:.[0].threads,c:.[0].c,run:.[0].run,rps:((map(.success)|add)/(map(.seconds)|max))}
    end
) | group_by(.threads,.c) | map(
    if length != 10 then error("expected 10 pairs")
    else (map(.rps)|sort) as $a | {threads:.[0].threads, connections_each:.[0].c,
        rps:{min:$a[0],median:(($a[4]+$a[5])/2),max:$a[9]}}
    end)
