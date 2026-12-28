# -*- coding: utf-8 -*-
"""补强审计：flag 闭环检查。

1. 所有 when.flag / when.notFlag 引用到的 flag，必须至少有一个选项能设置它
2. 所有选项设置了的 flag，检查是否有人读（只读不写/只写不读都要报）
"""
import glob
import io
import json
import os
import re
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

STORY = r"D:\dswork\边境公会\data\story"

scenes = {}
for f in sorted(glob.glob(os.path.join(STORY, "*.json"))):
    scenes.update(json.load(open(f, encoding="utf-8")))

read_flags = {}   # flag -> [谁在 when 里读]
write_flags = {}  # flag -> [谁在 do 里写]

for sid, sc in scenes.items():
    w = sc.get("when", {}) or {}
    for key in ("flag", "notFlag"):
        if key in w:
            read_flags.setdefault(w[key], []).append(sid)
    # 行级条件也算读（lines[].when）
    for ln in sc.get("lines", []):
        lw = ln.get("when", {}) or {}
        for key in ("flag", "notFlag"):
            if key in lw:
                read_flags.setdefault(lw[key], []).append(sid + "(行)")
    for i, ch in enumerate(sc.get("choices", [])):
        eff = ch.get("do") or {}
        if "flag" in eff:
            write_flags.setdefault(eff["flag"], []).append(f"{sid}#{i+1}")
        for f2 in eff.get("flags", []) or []:
            write_flags.setdefault(f2, []).append(f"{sid}#{i+1}")

# 代码里读的 flag（见闻面板、状态栏、结算判断等）
MAIN = r"D:\dswork\边境公会\scripts\main.gd"
if os.path.exists(MAIN):
    code = open(MAIN, encoding="utf-8").read()
    for m in re.finditer(r'flags\.has\("([A-Za-z0-9_]+)"\)', code):
        read_flags.setdefault(m.group(1), []).append("main.gd")

# 委托的 accept_flag / done_flag 也算读
_Q = os.path.join(r"D:\\dswork\\边境公会\\data", "quests.json")
if os.path.exists(_Q):
    for qid, q in json.load(open(_Q, encoding="utf-8")).items():
        for key in ("accept_flag", "done_flag"):
            if q.get(key):
                read_flags.setdefault(q[key], []).append(qid + "." + key)

print("=== 读了但没人写（这些场景永远进不去）===")
dead = sorted(set(read_flags) - set(write_flags))
if dead:
    for f in dead:
        print(f"  {f:<28} 被这些场景读：{read_flags[f]}")
else:
    print("  无")

print("\n=== 写了但没人读（写了也白写）===")
unused = sorted(set(write_flags) - set(read_flags))
if unused:
    for f in unused:
        print(f"  {f:<28} 由这些选项写：{write_flags[f]}")
else:
    print("  无")

print("\n=== 统计 ===")
print("读的 flag", len(read_flags), "| 写的 flag", len(write_flags))
