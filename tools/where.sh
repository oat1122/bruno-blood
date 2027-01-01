#!/bin/sh
# tools/where.sh cache | bruno | blood : ที่อยู่ของแคช, ต้นแบบ Bruno และซอร์สของ Blood บนเครื่องนี้
# ตั้งเองได้ด้วย BLOOD_CACHE_DIR, BRUNO_ORIGINAL, BLOOD_SOURCE ไม่งั้นหาที่เครื่องเดิม แล้วข้าง ๆ checkout หลัก
root=$(cd "$(dirname "$0")/.." && pwd)
main=$(git -C "$root" worktree list --porcelain 2>/dev/null | sed -n '1s/^worktree //p')
beside=$(dirname "${main:-$root}")
old=/Volumes/SSD1TB/caches
case "$1" in
cache) if [ -n "$BLOOD_CACHE_DIR" ]; then echo "$BLOOD_CACHE_DIR"; elif [ -d $old/blood ]; then echo $old/blood; else echo "$HOME/.cache/blood"; fi ;;
bruno) echo "${BRUNO_ORIGINAL:-$beside/bruno}" ;;
blood) if [ -n "$BLOOD_SOURCE" ]; then echo "$BLOOD_SOURCE"; elif [ -d $old/blood-src/v0.0.26 ]; then echo $old/blood-src/v0.0.26; else echo "$beside/blood-src/v0.0.26"; fi ;;
link) # เทสต์อ่านต้นแบบกับซอร์สของ Blood ผ่าน build/original และ build/blood
    mkdir -p "$root/build"
    [ -e "$root/build/original" ] || ln -sfn "$("$0" bruno)" "$root/build/original"
    [ -e "$root/build/blood" ] || ln -sfn "$("$0" blood)" "$root/build/blood" ;;
*) sed -n 2,3p "$0"; exit 64 ;;
esac
