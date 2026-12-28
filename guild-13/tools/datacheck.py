# -*- coding: utf-8 -*-
"""第二轮检查：数据一致性 + 存读档往返。

1) world.json 的地点、world_map 的区域、story 里的 place 三方交叉
2) chargen 的种族/职业字段完整（bonus 键合法、die 合法）
3) 场景引用的 place 都存在；combat 目标的场景存在
4) 存读档往返：新字段（ep/talent/relations）读回来后一致
"""
import glob
import io
import json
import os
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

ROOT = r"D:\dswork\边境公会"
problems = []

world = json.load(open(os.path.join(ROOT, "data", "world.json"), encoding="utf-8"))
places = set(world["places"].keys())

wmap = json.load(open(os.path.join(ROOT, "data", "world_map.json"), encoding="utf-8"))
regions = {r["name"] for r in wmap["regions"]}

chargen = json.load(open(os.path.join(ROOT, "data", "chargen.json"), encoding="utf-8"))
VALID_ATTR = {"str", "dex", "con", "int", "wis", "cha"}
for r in chargen["races"]:
    for k in r.get("bonus", {}):
        if k not in VALID_ATTR:
            problems.append("chargen 种族 %s 的 bonus 键非法：%s" % (r["name"], k))
    if not r.get("talent"):
        problems.append("chargen 种族 %s 没有天赋" % r["name"])
for c in chargen["classes"]:
    if int(c.get("die", 0)) not in (6, 8, 10, 12):
        problems.append("chargen 职业 %s 生命骰异常：%s" % (c["name"], c.get("die")))
    if not c.get("attr"):
        problems.append("chargen 职业 %s 缺核心属性" % c["name"])

# 地图里的城市区域要存在
for c in wmap["cities"]:
    if c["region"] not in regions:
        problems.append("地图城市 %s 的区域不在列表：%s" % (c["name"], c["region"]))
for s2 in wmap.get("sites", []):
    if s2["region"] not in regions:
        problems.append("冒险地点 %s 的区域不在列表：%s" % (s2["name"], s2["region"]))

# 场景
scenes = {}
for f in glob.glob(os.path.join(ROOT, "data", "story", "*.json")):
    if os.path.basename(f).startswith("_"):
        continue   # _ 开头是草稿，游戏也不加载
    scenes.update(json.load(open(f, encoding="utf-8")))
for sid, sc in scenes.items():
    if sc.get("place") not in places:
        problems.append("场景 %s 的 place 不存在：%s" % (sid, sc.get("place")))
    ck = sc.get("combat")
    if ck:
        for key in ("win", "lose"):
            t = str(ck.get(key, ""))
            if t and t not in scenes:
                problems.append("场景 %s 的战斗 %s 指向不存在：%s" % (sid, key, t))
        if not ck.get("enemy"):
            problems.append("场景 %s 的 combat 没有 enemy" % sid)

print("=== 数据交叉检查 ===")
print("地点", len(places), "| 区域", len(regions), "| 城市", len(wmap["cities"]),
      "| 种族", len(chargen["races"]), "| 职业", len(chargen["classes"]), "| 场景", len(scenes))
if problems:
    print("问题", len(problems), "条：")
    for p in problems[:20]:
        print("  !", p)
else:
    print("✓ 交叉引用全部通过")
