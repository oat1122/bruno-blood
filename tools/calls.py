#!/usr/bin/env python3
"""ฟังก์ชันใน apps/desktop/shell ที่รับ `mut s: State` และเรียกวนถึงตัวเอง ต้องจบด้วย []

Blood 0.0.26 ปฏิเสธ `mut` ของ State ทั้งแอปเมื่อมีวงแบบนี้ (cannot_mutate_immutable_borrow ราว 150 จุดพร้อมกัน)
"""
import os
import re
import sys

root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.setrecursionlimit(9999)

found = {}
for folder, _, files in os.walk(os.path.join(root, "apps/desktop/shell")):
    for name in files:
        if not name.endswith(".blood") or name.endswith("_tests.blood"):
            continue
        text = open(os.path.join(folder, name)).read()
        for m in re.finditer(r"^(?:pub |priv )?fn ([\w.]+)[^\n]*\{(.*?)(?=^\}|\}\n)", text, re.M | re.S):
            line = text[m.start():text.find("\n", m.start())]
            if "mut s: State" not in line:
                continue
            body = line if line.rstrip().endswith("}") else text[m.start():text.find("\n}", m.start())]
            found[m.group(1)] = (name, body.split("{", 1)[1] if "{" in body else "")

calls = {n: {k for k in found if re.search(r"(?<![\w.])" + re.escape(k) + r"\(mut s\b", body)} for n, (_, body) in found.items()}

index, low, stack, loops = {}, {}, [], []


def visit(n):
    index[n] = low[n] = len(index)
    stack.append(n)
    for k in calls[n]:
        if k not in index:
            visit(k)
            low[n] = min(low[n], low[k])
        elif k in stack:
            low[n] = min(low[n], index[k])
    if low[n] == index[n]:
        at = stack.index(n)
        group = stack[at:]
        del stack[at:]
        if len(group) > 1 or n in calls[n]:
            loops.append([f"{x} ({found[x][0]})" for x in group])


for n in calls:
    if n not in index:
        visit(n)

print(len(found), "functions", loops)
sys.exit(1 if loops else 0)
