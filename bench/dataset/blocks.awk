FNR==1 {if (NR!=1 && block!="") exit 1; block=""; meta=url=seq=0}
/^[a-z:-]+ \{$/ {
    if (block!="" || $1 !~ /^(meta|get|post|put|delete|headers|body:json|script:post-response|tests)$/) exit 1
    block=$1
    if (block=="meta") meta++
    next
}
/^}$/ {if (!block) exit 1; block=""; next}
/^  type: http$/ {if (block!="meta") exit 1}
/^  seq: [0-9]+$/ {if (block!="meta" || FILENAME !~ ("/" $2 ".bru$")) exit 1; seq++}
/^  url: http:\/\/127\.0\.0\.1:18080\// {if (block !~ /^(get|post|put|delete)$/ || meta!=1 || seq!=1) exit 1; url++; print FILENAME}
!/^  |^$/ {exit 1}
END {if (block!="" || url!=1) exit 1}
