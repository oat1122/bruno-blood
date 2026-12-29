#!/bin/sh
# ทางเดียวที่ใช้เรียก blood ใน repo นี้ ห้ามเรียก blood ตรง ๆ เพราะเครื่องมี RAM 16 GB
blood="$HOME/.blood/bin/blood"
[ "$1" = guide ] && exec "$blood" "$@"
export BLOOD_CACHE_DIR="${BLOOD_CACHE_DIR:-/Volumes/SSD1TB/caches/blood}"
export BLOOD_JOBS="${BLOOD_JOBS:-3}"
exec "$(dirname "$0")/queue.sh" compile "$blood" "$@"
