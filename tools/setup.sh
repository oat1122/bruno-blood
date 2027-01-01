#!/bin/sh
# เตรียมเครื่องใหม่ให้ทำงานกับ repo นี้ได้ สั่งซ้ำได้ ไม่แก้ของที่มีอยู่แล้ว
set -eu
cd "$(dirname "$0")/.."
version=0.0.26
bruno_commit=820a6da8d5fb4456e1c7e4a547fbc0342f8bfb8f
stop() { echo "หยุด: $*" >&2; exit 1; }

[ "$(uname -s)" = Darwin ] && [ "$(uname -m)" = arm64 ] || stop "ต้องเป็น Mac ชิป Apple Silicon"
[ "$(sw_vers -productVersion | cut -d. -f1)" -ge 15 ] || stop "ต้องเป็น macOS 15 ขึ้นไป"
xcode-select -p >/dev/null 2>&1 || stop "ติดตั้ง Command Line Tools ก่อนด้วยคำสั่ง xcode-select --install"

if [ ! -d "$HOME/.blood/toolchains/v$version" ]; then
    echo "ติดตั้ง Blood $version"
    script=$(mktemp)
    curl -fsSL https://blood-lang.org/install.sh -o "$script"
    if [ -x "$HOME/.blood/bin/blood" ]; then sh "$script" --version $version --no-default; else sh "$script" --version $version; fi
    rm -f "$script"
fi

bruno=$(tools/where.sh bruno)
if [ ! -d "$bruno" ]; then
    echo "ดึงต้นแบบ Bruno มาไว้ที่ $bruno (อ่านอย่างเดียว)"
    git init -q "$bruno"
    git -C "$bruno" fetch -q --depth 1 https://github.com/usebruno/bruno.git $bruno_commit
    git -C "$bruno" checkout -q FETCH_HEAD
fi
source=$(tools/where.sh blood)
[ -d "$source" ] || git clone -q --depth 1 --branch v$version https://github.com/anomalyco/blood.git "$source"

tools/where.sh link
tools/blood.sh pkg fetch
tools/blood.sh --version

if command -v colab >/dev/null; then
    echo "มีคำสั่ง colab แล้ว เปิดเครื่องทดสอบด้วย tools/colab.sh up"
else
    echo "ยังไม่มีคำสั่ง colab: ติดตั้งและล็อกอินเองก่อน หรือรันเทสต์บนเครื่องนี้ด้วย tools/blood.sh ทีละชุดเล็ก ๆ"
fi
echo "พร้อมแล้ว อ่าน AGENTS.md แล้วเริ่มที่ docs/tasks/README.md"
