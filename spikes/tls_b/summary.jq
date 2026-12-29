def median: sort | length as $n | (.[($n/2|floor)] + .[(($n-1)/2|floor)])/2;
def col($i): map(.[$i]) | median;
def stats:
    group_by([.[2], .[1]]) | map({
        width: .[0][2], client: .[0][1], rounds:length,
        rps:col(3), low:map(.[3])|min, high:map(.[3])|max,
        cpu_us:col(4), switches:col(5), peak_rss_mib:col(6),
        blood_allocs: (if .[0][1]=="oha" then null else col(7) end)
    });
split("\n") | map(select(length>0)|split(" ")|map(tonumber? // .)) | stats
| if all(.[]; .rounds==10) then . else error("missing runs") end
| group_by(.width)
| map(. as $g | map(select(.client=="oha"))[0] as $o
    | map(select(.client=="load"))[0] as $b
    | if ($b==null or $o==null) then error("missing pair") else
        {width:$b.width, results:$g,
         rate_ratio:($b.rps/$o.rps), cpu_ratio:($b.cpu_us/$o.cpu_us),
         miss:($b.rps < 0.8*$o.rps or $b.cpu_us > 1.5*$o.cpu_us)}
      end)
