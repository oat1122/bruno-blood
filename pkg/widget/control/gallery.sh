#!/bin/sh
set -eu
# desktop does not forward native hosting to widget. Run the renderer as its own test root.
root=$(cd "$(dirname "$0")/../../.." && pwd)
cd "$root"
mkdir -p pkg/widget/control/.blood
dir=$(mktemp -d "$root/pkg/widget/control/.blood/gallery.XXXXXX")
trap 'cd "$root" && rm -r "$dir"' EXIT
mkdir -p "$dir/pkg/widget" "$dir/docs/design"
export BLOOD_OFFLINE=1
printf '%s\n' 'Workspace { members: ["pkg/widget"], toolchain: "0.0.26" }' > "$dir/workspace.blood"
cp pkg/widget/package.blood "$dir/pkg/widget/"
for part in theme control overlay split graphic; do
    mkdir "$dir/pkg/widget/$part"
    cp pkg/widget/"$part"/*.blood "$dir/pkg/widget/$part/"
done
cat >> "$dir/pkg/widget/control/shot_tests.blood" <<'BLOOD'

test "retina gallery with native text" {
    provide { ui.WindowHost } {
        for pair in widget.theme.themes() {
            let s = Sheet { name: pair.0.clone(), t: pair.1.clone() }
            let mode = ui.SurfaceMode.Headless { scale: ui.BackingScale.Retina2x }
            let sh = ui.Window.open(1168.0, 944.0, "Controls", if s.name == "blood" { .Dark } else { .Light }, mode)
            defer sh.close()
            let scene = ui.Scene.open<u64>(512, 1168.0, 944.0)
            defer scene.close()
            scene.prefer(.Instant)
            for _ in 0..3 {
                scene.invalidate()
                let kind = scene.step_host_with(s, mut sh, sheet)
                assert sh.present_offscreen(mut scene, kind, false) > 0
            }
            let size = sh.pixel_size()
            assert size.w == 2336 && size.h == 1888
            let thai = ui.key("root").child("gallery").child("top").child("actions").child("states").child("กั้น น้ำ ปู่ที่ เก็บ")
            let row = scene.rect_of(thai) ?? ui.Rect.zero()
            let label = scene.rect_of(thai.child("label")) ?? ui.Rect.zero()
            assert row.h >= 26.0 && label.h > 0.0
            assert label.y >= row.y && label.y+label.h <= row.y+row.h
            assert label.x >= row.x && label.x+label.w <= row.x+row.w
            assert sh.screenshot("docs/design/gallery-${s.name}.png")
        }
    }
}
BLOOD
cd "$dir"
"$root/tools/blood.sh" pkg lock --offline
"$root/tools/blood.sh" test pkg/widget/control/shot_tests.blood --engine native
cp docs/design/gallery-*.png "$root/docs/design/"
