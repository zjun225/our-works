# -*- coding: utf-8 -*-
"""把 compose_world_map.py 里的归一化坐标写回 data/world_map.json。

坐标统一换算到 1000×720 的画布空间（x=nx*1000, y=ny*720），
main.gd 按 (x/1000, y/720) 的归一化比例定位按钮，和底图对得上。
"""
import io
import json
import os
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import compose_world_map as C  # noqa: E402

DATA = os.path.join(ROOT, "data", "world_map.json")
d = json.load(open(DATA, encoding="utf-8"))

rpos = {name: (nx, ny) for (name, nx, ny, _c) in C.REGIONS}
cpos = {name: (nx, ny) for (name, nx, ny) in C.CITIES}

changed = []
for r in d["regions"]:
    if r["name"] in rpos:
        nx, ny = rpos[r["name"]]
        r["x"], r["y"] = round(nx * 1000), round(ny * 720)
        changed.append(("region", r["name"]))

for c in d["cities"]:
    if c["name"] in cpos:
        nx, ny = cpos[c["name"]]
        c["x"], c["y"] = round(nx * 1000), round(ny * 720)
        changed.append(("city", c["name"]))

for st in d["starts"]:
    nx, ny = C.START[1], C.START[2]
    st["x"], st["y"] = round(nx * 1000), round(ny * 720)
    changed.append(("start", st["place"]))

d["_note"] = "坐标是归一化画布（1000×720）上的位置，对应 art/world_map_telas.png 的同一比例。"

json.dump(d, open(DATA, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
print("已更新", len(changed), "个坐标 ->", DATA)
for kind, name in changed:
    print("  ", kind, name)
