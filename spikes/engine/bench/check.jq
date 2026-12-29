if $name == "oha" then
    .statusCodeDistribution["200"] as $n |
    if .errorDistribution != {} or .summary.successRate != 1 or
        .summary.totalData != 11 * $n or (.statusCodeDistribution | length) != 1
    then error({errors:.errorDistribution,status:.statusCodeDistribution,summary:.summary}|tostring)
    else {success:$n,ns:(.summary.total*1e9),p50:(.latencyPercentiles.p50*1e9),p99:(.latencyPercentiles.p99*1e9)}
    end
elif $name == "stock" and .dials == $c then .
elif .allocs != 0 or .errors != 0 or .cancelled != 0 or .dials != $c or .hot <= 0 then error(tostring)
else . end |
if .success != $count or $count <= 0 or .ns < 3e9 then error({client:.,server:$count}|tostring)
else . + $usage + { $name, $t, $c, $run, server:$count, server_cpu:($after-$before) }
end
