#!/bin/sh
# ทางเดียวที่ใช้เรียก blood บน Mac ห้ามเรียก blood ตรง ๆ มันถือคิวของทั้งเครื่องและจำกัด RAM
here=$(dirname "$0")
blood="$HOME/.blood/bin/blood"
[ "$1" = guide ] && exec "$blood" "$@"
export BLOOD_CACHE_DIR="$("$here/where.sh" cache)"
export BLOOD_JOBS="${BLOOD_JOBS:-3}"
"$here/where.sh" link
exec "$here/queue.sh" compile "$blood" "$@"
