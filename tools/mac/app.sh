#!/bin/sh
# tools/mac/app.sh [OUT_DIR]  สร้าง bruno-blood.app แบบ release ที่เปิดจาก Finder ได้ (ค่าเริ่มต้น build/)
set -eu
root=$(cd "$(dirname "$0")/../.." && pwd)
out=${1:-$root/build}
name=bruno-blood
id=local.bruno-blood
app=$out/$name.app

if [ -e "$app" ]; then
    old=$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist" 2>/dev/null || true)
    [ "$old" = "$id" ] || { echo "$app ไม่ใช่แอปที่สคริปต์นี้สร้าง" >&2; exit 1; }
    ! pgrep -qf "$app/Contents/MacOS/$name" || { echo "$name เปิดอยู่ ปิดก่อนแล้วสั่งใหม่" >&2; exit 1; }
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
new=$work/$name.app
mkdir -p "$new/Contents/MacOS" "$new/Contents/Resources" "$out"

(cd "$root" && tools/blood.sh build apps/desktop --release --opt 3 -o "$new/Contents/MacOS/$name")

set=$work/icon.iconset
mkdir "$set"
for size in 16 32 128 256 512; do
    for scale in 1 2; do
        suffix=; [ $scale = 1 ] || suffix=@2x
        sips -s format png -z $((size * scale)) $((size * scale)) "$root/tools/mac/icon.svg" \
            --out "$set/icon_${size}x${size}$suffix.png" >/dev/null
    done
done
iconutil -c icns "$set" -o "$new/Contents/Resources/AppIcon.icns"

version=$(sed -n 's/^[[:space:]]*version:[[:space:]]*"\([^"]*\)".*/\1/p' "$root/apps/desktop/package.blood" | head -n 1)
[ -n "$version" ] || { echo "ไม่พบ version ใน apps/desktop/package.blood" >&2; exit 1; }
commit=$(git -C "$root" rev-parse --short=12 HEAD 2>/dev/null || true)

plist=$new/Contents/Info.plist
plutil -create xml1 "$plist"
put() { plutil -insert "$1" "-$2" "$3" "$plist"; }
put CFBundleExecutable string "$name"
put CFBundleIdentifier string "$id"
put CFBundleName string "$name"
put CFBundlePackageType string APPL
put CFBundleIconFile string AppIcon
put CFBundleShortVersionString string "$version"
[ -z "$commit" ] || put BrunoBloodCommit string "$commit"
put CFBundleVersion string 1
put LSMinimumSystemVersion string 15.0
put NSHighResolutionCapable bool true
put NSSupportsAutomaticGraphicsSwitching bool true
plutil -lint -s "$plist"
codesign --force --sign - --identifier "$id" "$new"
codesign --verify --deep --strict "$new"

rm -rf "$app"
mv "$new" "$app"
echo "$app"
