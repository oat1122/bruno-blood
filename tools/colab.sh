#!/bin/sh
# รัน check และ test บนเครื่อง Linux ของ Colab แทนเครื่องนี้ ส่งไฟล์ที่ยังไม่ commit ไปด้วย
# tools/colab.sh up | down | check | test <ไฟล์หรือโฟลเดอร์ …> | get <ไฟล์ที่เทสต์สร้าง>
# COLAB_SESSION = ชื่อเครื่อง · ผลเต็มอยู่ที่ build/colab/ · ออกด้วย 75 = เครื่องไม่พร้อม ไม่ใช่เทสต์ไม่ผ่าน
set -u
vm=${COLAB_SESSION:-blood}
root=$(cd "$(dirname "$0")/.." && pwd)
name=$(basename "$root")
line=${TMPDIR:-/tmp}/bruno-blood-colab-$vm.lock
out=$root/build/colab
cd "$root" || exit 1

# Colab รับ ssh ได้ทีละสาย
on() { lockf -s -k "$line" colab ssh -s "$vm" -- "$1" </dev/null; }
say() { echo "colab: $*" >&2; }
# คำสั่ง status พลาดเป็นบางครั้งทั้งที่เครื่องเปิดอยู่
alive() {
    for _ in 1 2 3 4 5 6 7 8; do
        was=$(colab status -s "$vm" 2>&1)
        case $was in *Hardware:*) return ;; *"not found"* | *"No active"*) break ;; esac
        sleep 5
    done
    say "$was"; return 1
}

up() {
    alive || colab new -s "$vm" --high-mem >&2 || { say "เปิดเครื่องไม่ได้ ดู colab sessions"; exit 75; }
    lockf -s -k "$line" colab ssh -s "$vm" -- bash <"$root/tools/colab/vm.sh" >&2 || exit 75
}

send() {
    mkdir -p "$out"
    index=$(mktemp -u); pack=$(mktemp)
    (export GIT_INDEX_FILE="$index"; git read-tree HEAD && git add -A && git archive --format=tar.gz -o "$pack" "$(git write-tree)") || exit 1
    for try in 1 2 3 4; do
        lockf -s -k "$line" colab upload -s "$vm" "$pack" "/content/in/$name.tgz" >/dev/null && break
        [ "$try" = 4 ] && exit 75
        sleep 5
    done
    rm -f "$index" "$pack"
}

run() {
    alive || { say "ยังไม่มีเครื่อง $vm เปิดด้วย tools/colab.sh up"; exit 75; }
    send
    id=$(date +%H%M%S)-$$
    args=""
    for a in "$@"; do args="$args '$(printf %s "$a" | sed "s/'/'\\\\''/g")'"; done
    on "nohup /content/job.sh '$name' $id $args >/dev/null 2>&1 &" || exit 75
    say "เริ่มแล้ว $name $id"
    while :; do
        sleep "${COLAB_POLL:-6}"
        code=$(on "cat /content/log/$id.rc 2>/dev/null") || continue
        case $code in [0-9] | [0-9][0-9] | [0-9][0-9][0-9]) break ;; esac
    done
    for _ in 1 2 3 4 5 6; do
        on "cat /content/log/$id.txt; echo 'end of $id'" >"$out/$id.txt"
        /usr/bin/grep -q "^end of $id" "$out/$id.txt" && break
        sleep 5
    done
    /usr/bin/grep -nE '^error|^refused |fail cases|timeout cases|listed=|^ok: |panicked' "$out/$id.txt" | cut -c1-600 | tail -60
    mac=$(/usr/bin/grep -cE '^refused .*os = "macos"' "$out/$id.txt")
    [ "$mac" = 0 ] || say "$mac เทสต์ต้องรันบน Mac ด้วย tools/blood.sh test"
    # เทสต์ทั้งกลุ่มรวมเป็นโปรแกรมเดียว ไฟล์เดียวที่ใช้ TLS ของ macOS ทำให้ทั้งกลุ่มเปิดไม่ขึ้นบน Linux
    tls=$(/usr/bin/grep -c 'undefined symbol: kSec' "$out/$id.txt")
    [ "$tls" = 0 ] || say "$tls เทสต์ไม่ได้รัน เพราะไฟล์เหล่านี้ใช้ TLS ของ macOS ให้แยกไปรันบน Mac แล้วสั่งที่เหลือใหม่:" \
        $(shift; for a in "$@"; do [ ! -e "$a" ] || /usr/bin/grep -rl --include='*_tests.blood' 'mac\.tls' "$a"; done)
    say "ออกด้วย $code · ผลเต็ม build/colab/$id.txt"
    exit "$code"
}

case "${1:-}" in
up) up ;;
down) colab stop -s "$vm" ;;
check) run check --all-errors . ;;
test) shift; [ $# -gt 0 ] || { say "ระบุไฟล์หรือโฟลเดอร์ ไม่รันชุดเต็ม"; exit 64; }; run test --show-output "$@" --skip-tag slow ;;
get) mkdir -p "$out"; lockf -s -k "$line" colab download -s "$vm" "/content/w/$name/$2" "$out/$(basename "$2")" ;;
*) sed -n 2,4p "$0"; exit 64 ;;
esac
