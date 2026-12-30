# The only external package in this temporary workspace is the already locked regex dependency of script.
mkdir "$stage/pkg" "$stage/vendor"
cp -R pkg/model pkg/convert pkg/script pkg/collection pkg/store "$stage/pkg/"
cp -R vendor/yaml vendor/lua "$stage/vendor/"
awk '/^    LockedDep / { block = ""; keep = 0 }
     { block = block $0 "\n" }
     /name: "regex"/ { keep = 1 }
     /^    }/ && keep { print "Lock { deps: ["; printf "%s", block; print "] }" }' package.lock > "$stage/package.lock"
cp compat/postman/workspace.template "$stage/workspace.blood"
