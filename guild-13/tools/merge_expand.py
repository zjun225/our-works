# -*- coding: utf-8 -*-
"""把三份扩写稿合并进正式场景文件：只替换 lines，其余键原样保留。

合并前先备份原文件到 tools/incoming/backup/。
"""
import glob
import io
import json
import os
import shutil
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

ROOT = r"D:\dswork\边境公会"
STORY = os.path.join(ROOT, "data", "story")
INCOMING = os.path.join(ROOT, "tools", "incoming")
BACKUP = os.path.join(INCOMING, "backup")
os.makedirs(BACKUP, exist_ok=True)

# 载入正式文件
files = {}
for f in sorted(glob.glob(os.path.join(STORY, "*.json"))):
    if os.path.basename(f).startswith("_"):
        continue
    files[f] = json.load(open(f, encoding="utf-8"))

# 备份
for f in files:
    shutil.copy2(f, os.path.join(BACKUP, os.path.basename(f)))

# 合并
merged, missing = [], []
for src in sorted(glob.glob(os.path.join(INCOMING, "_expand_*.json"))):
    incoming = json.load(open(src, encoding="utf-8"))
    for sid, payload in incoming.items():
        new_lines = payload.get("lines", [])
        hit = None
        for f, d in files.items():
            if sid in d:
                hit = f
                break
        if hit is None:
            missing.append(sid)
            continue
        old_n = sum(len(x.get("t", "")) for x in files[hit][sid].get("lines", []))
        files[hit][sid]["lines"] = new_lines
        new_n = sum(len(x.get("t", "")) for x in new_lines)
        merged.append((sid, old_n, new_n, os.path.basename(hit)))

for f, d in files.items():
    json.dump(d, open(f, "w", encoding="utf-8"), ensure_ascii=False, indent=2)

print("合并 %d 场：" % len(merged))
for sid, o, n, f in merged:
    print("  %-18s %4d -> %4d 字  %s" % (sid, o, n, f))
if missing:
    print("!! 找不到归属文件：", missing)

# 总字数
total = 0
for f in glob.glob(os.path.join(STORY, "*.json")):
    if os.path.basename(f).startswith("_"):
        continue
    d = json.load(open(f, encoding="utf-8"))
    total += sum(sum(len(l.get("t", "")) for l in v.get("lines", [])) for v in d.values())
print("全项目正文合计：", total, "字")
