# เตรียมเครื่อง Colab ให้รัน Blood รุ่นที่ปักไว้ สั่งซ้ำได้
set -eu
version=0.0.26
mkdir -p /content/in /content/log /content/w /content/cache
if [ ! -x "$HOME/.blood/bin/blood" ]; then
    curl -fsSL https://blood-lang.org/install.sh -o /content/install.sh
    sh /content/install.sh --version $version >/content/log/install.txt 2>&1
fi
if ! command -v clang-18 >/dev/null; then
    apt-get update -q >/content/log/apt.txt 2>&1
    apt-get install -y -q clang-18 lld-18 rsync >>/content/log/apt.txt 2>&1
fi
# เทสต์ของหน้าต่างลิงก์กับ framework ของ macOS แม้ไม่ได้เรียก ให้ลิงก์ผ่าน แล้วล้มเฉพาะเทสต์ที่เรียกจริง
mkdir -p /content/cc
cat >/content/cc/clang.new <<'LINK'
#!/bin/sh
case " $* " in
*" -c "* | *" --version "* | *" -E "* | *" -S "* | *" -### "* | *" -print"*) exec clang-18 "$@" ;;
*) exec clang-18 "$@" -Wl,--unresolved-symbols=ignore-all -latomic ;;
esac
LINK
chmod +x /content/cc/clang.new; mv /content/cc/clang.new /content/cc/clang
command -v rsync >/dev/null || apt-get install -y -q rsync >>/content/log/apt.txt 2>&1
# ต้นแบบ Bruno กับซอร์สของ Blood ที่เทสต์บางตัวอ่าน
if [ ! -d /content/bruno/packages ]; then
    git init -q /content/bruno
    git -C /content/bruno fetch -q --depth 1 https://github.com/usebruno/bruno.git 820a6da8d5fb4456e1c7e4a547fbc0342f8bfb8f
    git -C /content/bruno checkout -q FETCH_HEAD
fi
[ -d /content/blood-src/pkg ] || git clone -q --depth 1 --branch v$version https://github.com/anomalyco/blood.git /content/blood-src
cat >/content/job.new <<'JOB'
#!/bin/bash
# job.sh <ชื่อ worktree> <เลขงาน> <คำสั่งของ blood …>
name=$1 id=$2; shift 2
export PATH=$HOME/.blood/bin:$PATH BLOOD_JOBS=2 BLOOD_CACHE_DIR=/content/cache BLOOD_CC=/content/cc/clang
log=/content/log/$id.txt
exec 8>/content/in/$name.lock; flock 8
mkdir -p /content/stage/$name /content/w/$name
new=$(mktemp -d /content/stage/$name/XXXXXX)
tar xzf /content/in/$name.tgz -C $new && rsync -rlpc --delete --exclude=/build --exclude=.blood $new/ /content/w/$name/ && rm -rf "$new"
cd /content/w/$name || exit 1
mkdir -p build; ln -sfn /content/bruno build/original; ln -sfn /content/blood-src build/blood
while :; do
    for slot in 1 2 3 4 5; do
        flock -n -E 99 /content/slot$slot blood "$@" >$log 2>&1; code=$?
        [ $code -ne 99 ] && break 2
    done
    sleep 1
done
echo $code >/content/log/$id.rc.new; mv /content/log/$id.rc.new /content/log/$id.rc
JOB
chmod +x /content/job.new; mv /content/job.new /content/job.sh
"$HOME/.blood/bin/blood" --version
