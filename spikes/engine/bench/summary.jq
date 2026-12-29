def rate: .success * 1e9 / .ns;
def cpu: (.user + .sys) * 1e6 / .success;
def cores: (.user + .sys) * 1e9 / .ns;
def median: sort | length as $n | (.[($n/2|floor)] + .[(($n-1)/2|floor)]) / 2;
def fmt(k): (. * k | round) / k | tostring;
def stats(f; k):
    map(f) | "\(median|fmt(k)) [\(min|fmt(k))–\(max|fmt(k))]";
def row:
    [.[0].c, .[0].name, .[0].t, length, stats(rate;1), stats(cpu;1000),
     stats(.switches;10), stats(.peak / 1e6;1000), stats(.p50/1000;10),
     stats(.p99/1000;10), stats(cores;100), stats(.server_cpu * 1e9 / .ns;100)]
    | map(tostring) | "| " + join(" | ") + " |";
def valid:
    .success == .server and .success > 0 and .ns >= 3e9 and .peak > 0 and
    .user > 0 and .sys > 0 and .switches > 0 and .p99 >= .p50 and .p50 > 0 and
    (.name == "stock" or .name == "oha" or
      (.hot > 0 and .dials == .c and .errors == 0 and .timeouts == 0 and .cancelled == 0 and .allocs == 0)) and
    (if .name == "engine" or .name == "oha" then
       .maxBatch <= 100 and (.c <= 50 or .sockets == .c)
     else true end);
def ratio(f): (.[1]|map(f)|median) / (.[0]|map(f)|median);
. as $rows | .[0].name as $first |
if any(range(0; length);
    $rows[.].run != (1 + (. / 2 | floor)) or
    ($rows[.].name == $first) != (. % 4 == 0 or . % 4 == 3))
then error("expected alternating AB/BA pairs") else . end |
group_by(.name) | sort_by(.[0].name != $first) |
if length != 2 or any(.[]; length < 5 or (map(.run)|sort) != [range(1;length+1)]
   or (map(.t)|unique|length) != 1) or (.[0]|length) != (.[1]|length)
   or (flatten|map(.c)|unique|length) != 1 or any(.[][]; valid|not)
then error("missing pair, mixed setting or invalid result") else . end |
if $mode == "ratios" then
    ratio(rate) as $r | ratio(cpu) as $u | ratio(.peak) as $m |
    [.[0][0].c, "\(.[1][0].name)/\(.[0][0].name)", "\(.[1][0].t)/\(.[0][0].t)",
     ($r|fmt(1000)), ($u|fmt(1000)), ($m|fmt(1000)),
     (if .[0][0].name != "oha" then "–" elif $r >= 0.9 and $u <= 1.2 and $m <= 1.5 then "PASS" else "FAIL" end)]
    | map(tostring) | "| " + join(" | ") + " |"
else .[] | row end
