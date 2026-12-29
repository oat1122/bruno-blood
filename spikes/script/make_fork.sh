#!/bin/sh
# Copies the spike into on_fork/, wired to lua_fork instead of the published lua, so both can be
# tested and timed. on_fork/ is generated: delete it when done.
set -e
cd "$(dirname "$0")"
rm -rf on_fork && mkdir on_fork
for f in value wire host prelude sample main host_tests isolation_tests; do
    sed -E -e 's/([^A-Za-z_.])lua\./\1lua_fork./g' -e 's/spike_script/spike_fork/g' $f.blood > on_fork/$f.blood
done
sed -i '' -e 's/lua_fork\.compile(PRELUDE)/lua_fork.compile(PRELUDE, lua_fork.Limits.standard(), "=bru")/' \
    -e 's/lua_fork\.compile(source)/lua_fork.compile(source, lua_fork.Limits.standard(), "$name.lua")/' \
    -e 's/^    fn print(line: str) .*/&\n    fn cancelled() -> bool { std.tasks.scope_cancelled() }/' \
    on_fork/host.blood on_fork/main.blood on_fork/isolation_tests.blood
sed -i '' 's/FAIL fails | expected/FAIL fails | main.lua:14: expected/' on_fork/host_tests.blood
cp fork_tests.txt on_fork/fork_tests.blood
cat > on_fork/package.blood <<'P'
Package {
    name: "spike_fork"
    version: "0.0.1"
    entry: "spike_fork.main"
    deps: [Dep { name: "lua_fork" }]
}
P
