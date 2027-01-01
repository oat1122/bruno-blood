# แก้ conflict ของ git merge ระดับคำ: python3 tools/words.py
# สองฝั่งเพิ่มในรายการที่คั่นด้วย | หรือ || หรือ , ตรงที่เดียวกัน = เก็บทั้งคู่ · กรณีอื่นเก็บบรรทัดของทั้งสองฝั่งต่อกันและพิมพ์ให้อ่านก่อน commit
import re
import subprocess
import tempfile

TOKEN = re.compile(r"[ \t]*\n[ \t]*|\.?\w+(?:\([^()\n]*\))?(?: \{ \.\. \})?|\s+|[^\w\s]")
HUNK = re.compile(r"<<<<<<< [^\n]*\n(.*?)\|\|\|\|\|\|\| [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n", re.S)
BOTH = re.compile(r"<<<<<<< [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n", re.S)


def run(*args):
    return subprocess.run(args, capture_output=True, text=True).stdout


def words(text):
    path = tempfile.mktemp()
    with open(path, "w") as out:
        out.writelines(t.replace("\n", "\x01") + "\n" for t in TOKEN.findall(text))
    return path


def solve(name, hunk):
    ours, base, theirs = hunk.groups()
    merged = run("git", "merge-file", "-p", "-q", words(ours), words(base), words(theirs))
    done, at, clear = "", 0, True
    for both in BOTH.finditer(merged):
        done += merged[at:both.start()].replace("\n", "")
        a, b = (side.replace("\n", "") for side in both.groups())
        mark = re.search(r"(\|\||\||,)\s*$", done)
        if mark and a and b and "\x01" not in a + b:
            done += f"{a}{', ' if mark[1] == ',' else ' ' + mark[1] + ' '}{b}"
        else:
            clear = False
        at = both.end()
    if clear:
        return (done + merged[at:].replace("\n", "")).replace("\x01", "\n")
    known = set(base.split("\n"))
    kept = ours + "".join(l + "\n" for l in theirs.split("\n")[:-1] if l not in known and l not in ours.split("\n"))
    print(f"-- {name}: อ่านตรงนี้\n{kept}")
    return kept


for name in run("git", "diff", "--name-only", "--diff-filter=U").split():
    run("git", "checkout", "--conflict=diff3", "--", name)
    with open(name) as file:
        text = HUNK.sub(lambda hunk: solve(name, hunk), file.read())
    with open(name, "w") as file:
        file.write(text)
    print("แก้แล้ว", name)
