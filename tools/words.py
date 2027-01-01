# แก้ conflict ของ git merge ระดับคำ: python3 tools/words.py · จุดที่สองฝั่งใส่ตรงที่เดียวกันจะพิมพ์ออกมาและเก็บไว้ทั้งคู่ ให้อ่านก่อน commit
import subprocess,re,tempfile,os,sys
def sh(*a): return subprocess.run(a,capture_output=True,text=True)
T=re.compile(r"[ \t]*\n[ \t]*|\.?\w+(?:\([^()\n]*\))?(?: \{ \.\. \})?|\s+|[^\w\s]")
H=re.compile(r"<<<<<<< [^\n]*\n(.*?)\|\|\|\|\|\|\| [^\n]*\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n",re.S)
files=sh("git","diff","--name-only","--diff-filter=U").stdout.split()
for f in files:
    sh("git","checkout","--conflict=diff3","--",f); s=open(f).read()
    if "<<<<<<<" not in s: continue
    def solve(m):
        d=tempfile.mkdtemp(); ps=[]
        for name,t in zip("obt",(m.group(1),m.group(2),m.group(3))):
            toks=T.findall(t); assert "".join(toks)==t
            p=f"{d}/{name}"; open(p,"w").write("".join(k.replace("\n","\x01")+"\n" for k in toks)); ps.append(p)
        plain=sh("git","merge-file","-p","-q",*ps)
        if plain.returncode!=0: print(f"-- {f}: both at the same place ({plain.returncode}):", m.group(0)[:0])
        u=sh("git","merge-file","-p","-q","--union",*ps).stdout
        r="".join(l for l in u.split("\n")).replace("\x01","\n")
        if plain.returncode!=0:
            for c in re.findall(r"<<<<<<<.*?>>>>>>> [^\n]*",plain.stdout,re.S): print("   "+c.replace("\n","").replace("\x01","\\n")[:700])
        return r
    n=H.sub(solve,s); open(f,"w").write(n); print("solved",f, "LEFT" if re.search(r"^(<{7}|>{7}) ",n,re.M) else "")
