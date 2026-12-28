# -*- coding: utf-8 -*-
"""结构审计：查现有四个检查工具不管的东西。

1. 场景 goto / goto_scene 目标是否存在、place 是否存在
2. 委托的 accept_flag / done_flag 是否真的有人写
3. world_map 坐标是否越界、区域/城市名与 world.json 是否对得上
4. 数据里引用但项目里不存在的资源（bg / bgm）
5. main.gd 里的 TODO / FIXME / 注释掉的死代码痕迹
6. 未被引用的图片资源（art 下没用到的）
7. 存档字段与 load_game 是否一致（存了没读 / 读了没存）
"""
import glob
import io
import json
import os
import re
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

ROOT = r"D:\dswork\边境公会"
DATA = os.path.join(ROOT, "data")
STORY = os.path.join(DATA, "story")

problems = []


def add(kind, msg):
    problems.append((kind, msg))


scenes = {}
for f in sorted(glob.glob(os.path.join(STORY, "*.json"))):
    d = json.load(open(f, encoding="utf-8"))
    for sid, sc in d.items():
        sc["_file"] = os.path.basename(f)
        scenes[sid] = sc

world = json.load(open(os.path.join(DATA, "world.json"), encoding="utf-8"))
places = world.get("places", {})
place_ids = set(places.keys())
wm = json.load(open(os.path.join(DATA, "world_map.json"), encoding="utf-8"))
quests = json.load(open(os.path.join(DATA, "quests.json"), encoding="utf-8"))

# ---------- 1. 场景跳转 ----------
for sid, sc in scenes.items():
    if sc.get("place", "") not in place_ids:
        add("场景地点不存在", f"{sid} → place={sc.get('place')}")
    for i, ch in enumerate(sc.get("choices", [])):
        g = ch.get("goto")
        if g and g not in place_ids:
            add("选项 goto 不存在", f"{sid}#{i+1} → {g}")
        gs = ch.get("goto_scene")
        if gs and gs not in scenes:
            add("选项 goto_scene 不存在", f"{sid}#{i+1} → {gs}")
        ck = ch.get("check") or {}
        for key in ("success", "fail", "crit"):
            t = ck.get(key)
            if t and t not in scenes:
                add("检定分支场景不存在", f"{sid}#{i+1} {key} → {t}")
    ext = sc.get("extended") or {}
    for key in ("success", "fail"):
        t = ext.get(key)
        if t and t not in scenes:
            add("延长检定场景不存在", f"{sid} {key} → {t}")

# ---------- 2. 委托 flag ----------
written = set()
for sc in scenes.values():
    for ch in sc.get("choices", []):
        eff = ch.get("do") or {}
        if "flag" in eff:
            written.add(eff["flag"])
        for f2 in eff.get("flags", []) or []:
            written.add(f2)
for qid, q in quests.items():
    for key in ("accept_flag", "done_flag"):
        fl = q.get(key, "")
        if fl and fl not in written:
            add("委托 flag 没人写", f"{qid}.{key} = {fl}")

# ---------- 3. 地图坐标 ----------
for r in wm.get("regions", []):
    if not (0 <= r["x"] <= 1000 and 0 <= r["y"] <= 720):
        add("区域坐标越界", f"{r['name']} ({r['x']},{r['y']})")
for c in wm.get("cities", []):
    if not (0 <= c["x"] <= 1000 and 0 <= c["y"] <= 720):
        add("城市坐标越界", f"{c['name']} ({c['x']},{c['y']})")
if len(wm.get("regions", [])) != 9:
    add("区域数不对", f"{len(wm.get('regions', []))} 个（应 9）")
if len(wm.get("cities", [])) != 9:
    add("城市数不对", f"{len(wm.get('cities', []))} 个（应 9）")

# ---------- 4. 资源引用 ----------
missing_assets = set()
for pid, p in places.items():
    for key, folder in (("bg", "art/bg"), ("bgm", "audio/bgm")):
        v = str(p.get(key, ""))
        if v == "":
            continue
        hit = False
        for ext in (".png", ".jpg", ".svg", ".wav", ".ogg", ".mp3"):
            if os.path.exists(os.path.join(ROOT, folder, v + ext)):
                hit = True
                break
        if not hit:
            missing_assets.add(f"{pid}.{key} = {v}")
for m in sorted(missing_assets):
    add("资源文件缺失", m)

# ---------- 5. 代码痕迹 ----------
main_gd = open(os.path.join(ROOT, "scripts", "main.gd"), encoding="utf-8").read()
for m in re.finditer(r"^\s*#\s*(TODO|FIXME|XXX|HACK).*$", main_gd, re.M):
    add("代码待办", m.group(0).strip()[:100])

# 重复函数
names = re.findall(r"^func (\w+)", main_gd, re.M)
dup = sorted({n for n in names if names.count(n) > 1})
for d in dup:
    add("重复函数", d)

# ---------- 6. 未引用图片 ----------
art_files = []
for dirpath, _, filenames in os.walk(os.path.join(ROOT, "art")):
    if os.sep + "portraits" in dirpath:
        continue
    for fn in filenames:
        if fn.endswith((".png", ".svg", ".jpg")) and not fn.endswith(".import"):
            art_files.append(os.path.relpath(os.path.join(dirpath, fn), ROOT).replace("\\", "/"))

game_state = open(os.path.join(ROOT, "scripts", "game_state.gd"), encoding="utf-8").read()
all_code = main_gd + game_state + json.dumps(world, ensure_ascii=False) + json.dumps(wm, ensure_ascii=False)
unused_art = []
for a in art_files:
    base = os.path.splitext(os.path.basename(a))[0]
    if base not in all_code:
        unused_art.append(a)
if unused_art:
    add("未被引用的美术资源", f"{len(unused_art)} 个：" + "、".join(unused_art[:8]))

# ---------- 7. 存档字段一致性 ----------
m_save = re.search(r"func save_game\([^)]*\)[^{]*\{(.*?)\n\t\}", game_state, re.S)
m_load = re.search(r"func load_game\([^)]*\)[^{]*\{(.*?)\n\}", game_state, re.S)
if m_save:
    saved = set(re.findall(r'"(\w+)":', m_save.group(1)))
    loaded = set(re.findall(r'd\.get\("(\w+)"', game_state))
    for k in sorted(saved - loaded - {"hero"}):
        add("存了没读", k)

print("=== 结构审计 ===")
if not problems:
    print("没有发现问题")
else:
    groups = {}
    for kind, msg in problems:
        groups.setdefault(kind, []).append(msg)
    for kind, items in groups.items():
        print(f"\n【{kind}】{len(items)} 条")
        for it in items:
            print("  -", it)
print(f"\n合计 {len(problems)} 条")
