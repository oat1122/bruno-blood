#!/bin/sh
# make-app.sh BINARY ICON.png OUT.app BUNDLE_ID [URL_SCHEME]
# Builds an ad-hoc signed app. AGENT=1 keeps it out of the Dock.
set -eu
[ $# -ge 4 ] || { sed -n '2,3p' "$0" >&2; exit 2; }
bin=$1 icon=$2 app=$3 id=$4 scheme=${5:-}
name=$(basename "$app" .app)
[ ! -e "$app" ] || { echo "$app already exists" >&2; exit 1; }

mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin" "$app/Contents/MacOS/$name"

set_dir=$(mktemp -d)
trap 'rm -rf "$set_dir"' EXIT
mkdir "$set_dir/icon.iconset"
for size in 16 32 128 256 512; do
    sips -z $size $size "$icon" --out "$set_dir/icon.iconset/icon_${size}x${size}.png" > /dev/null
    sips -z $((size * 2)) $((size * 2)) "$icon" --out "$set_dir/icon.iconset/icon_${size}x${size}@2x.png" > /dev/null
done
iconutil -c icns "$set_dir/icon.iconset" -o "$app/Contents/Resources/AppIcon.icns"

plist=$app/Contents/Info.plist
plutil -create xml1 "$plist"
put() { plutil -insert "$1" "-$2" "$3" "$plist"; }
put CFBundleExecutable string "$name"
put CFBundleIdentifier string "$id"
put CFBundleName string "$name"
put CFBundlePackageType string APPL
put CFBundleIconFile string AppIcon
put CFBundleShortVersionString string 0.0.1
put CFBundleVersion string 1
put LSMinimumSystemVersion string 15.0
put NSHighResolutionCapable bool true
[ "${AGENT:-0}" = 0 ] || put LSUIElement bool true
if [ -n "$scheme" ]; then
    put CFBundleURLTypes json "[{\"CFBundleURLName\":\"$id\",\"CFBundleURLSchemes\":[\"$scheme\"]}]"
fi
plutil -lint -s "$plist"

codesign --force --sign - --identifier "$id" "$app"
codesign --verify --deep --strict "$app"
echo "made $app"
