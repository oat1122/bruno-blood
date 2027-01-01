def median: sort | length as $n | (.[($n/2|floor)] + .[(($n-1)/2|floor)])/2;
def rounded: (.*1000|round)/1000;
def stats: [median, min, max];
map(select(.client)) | group_by([.protocol,.c])[] |
(if .[0].protocol=="tls" then 5 else 10 end) as $pairs |
if length!=2*$pairs or any(.[]; .success!=.server)
   then error("invalid sample set") else . end |
. as $all |
if any(range(0;length); . as $i | $all[$i].round != (1+($i/2|floor)) or
   $all[$i].client != (if ($i%4==0 or $i%4==3) then "engine" else "oha" end)) then error("invalid order") else . end |
group_by(.client) | map({client:.[0].client, rps:map(.rps)|stats, cpu_us:map(.cpu_us)|stats, peak_mb:map(.peak_mb)|stats}) as $rows |
{protocol:.[0][0].protocol, connections:.[0][0].c, pairs:$pairs,
 clients:($rows|map((.rps,.cpu_us,.peak_mb) |= map(rounded))),
 ratios: (["rps","cpu_us","peak_mb"]|map(. as $k | ($rows[0][$k][0]/$rows[1][$k][0])|rounded))}
