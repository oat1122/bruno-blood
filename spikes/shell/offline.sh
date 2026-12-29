#!/bin/sh
set -eu
root=$PWD
src=/Volumes/SSD1TB/caches/blood-src/v0.0.26
cd spikes/shell
mkdir -p .blood/local/pkg .blood/local/app
for p in abi color gpu motion ui verify; do
    if [ ! -d ".blood/local/pkg/$p" ]; then cp -R "$src/pkg/$p" .blood/local/pkg/; fi
done
cat > .blood/local/workspace.blood <<'END'
Workspace {
    members: ["app", "pkg/*", "pkg/ui/app", "pkg/ui/authority", "pkg/ui/doc", "pkg/ui/handoff", "pkg/ui/render_plan", "pkg/ui/tokens"]
    toolchain: "0.0.26"
}
END
for f in *.blood */*.blood; do
    [ -f "$f" ] || continue
    mkdir -p ".blood/local/app/$(dirname "$f")"
    if [ "$f" = package.blood ]; then
        sed 's/, source: .Blood//g; s/, allow_callbacks: .*]//' "$f" > .blood/local/app/package.blood
    else
        cp "$f" ".blood/local/app/$f"
    fi
done
cd .blood/local
exec "$root/tools/blood.sh" "$@"
