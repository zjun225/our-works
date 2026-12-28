# -*- coding: utf-8 -*-
"""项目自检：数据完整性 + 规范符合度。

查这些：
1. 场景的 place 是否存在
2. 每个场景是否 ≥3 个预设选项
3. 每个选项是否带 risk/tendency 或 check（样式信息）
4. 所有 goto / goto_scene 目标是否存在（死链）
5. check 的 success/fail/crit 场景是否存在
6. 每个选项的 do 里有没有拼错的键
7. 每场字数（叙述+台词）
8. 有没有写出来但永远到不了的场景
"""
import glob
import io
import json
import os
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

ROOT = r"D:\dswork\边境公会"
WORLD = os.path.join(ROOT, "data", "world.json")
STORY = os.path.join(ROOT, "data", "story")

VALID_EFFECTS = {"flag", "flags", "money", "exp", "hp", "mp", "rank", "item", "goto", "turn", "oil", "salt", "people", "morale", "lamp", "mem", "rel", "clock"}

world = json.load(open(WORLD, encoding="utf-8"))
places = set(world["places"].keys())

scenes = {}
srcfile = {}
for f in sorted(glob.glob(os.path.join(STORY, "*.json"))):
    if os.path.basename(f).startswith("_"):
        continue
    d = json.load(open(f, encoding="utf-8"))
    for k, v in d.items():
        if k in scenes:
            print("!! 场景 id 重复：", k, "在", os.path.basename(f), "和", srcfile[k])
        scenes[k] = v
        srcfile[k] = os.path.basename(f)

print("=== 基本 ===")
print("地点", len(places), "| 场景", len(scenes))

problems = []
referenced = set()

for sid, sc in scenes.items():
    place = sc.get("place", "")
    if place not in places:
        problems.append(f"{sid}: place '{place}' 不在 world.json")
    lines = sc.get("lines", [])
    if not lines:
        problems.append(f"{sid}: 没有正文")
    chs = sc.get("choices", [])
    self_ui = ("extended" in sc) or ("combat" in sc)   # 这两种场景自己生成按钮
    if len(chs) < 3 and not self_ui:
        problems.append(f"{sid}: 只有 {len(chs)} 个预设（要求 ≥3）")
    for i, ch in enumerate(chs):
        tag = f"{sid}#{i+1}"
        # 目标
        tgt_scene = ch.get("goto_scene", "")
        tgt_place = ch.get("goto", "")
        if tgt_scene:
            referenced.add(tgt_scene)
            if tgt_scene not in scenes:
                problems.append(f"{tag}: goto_scene '{tgt_scene}' 不存在")
        if tgt_place:
            if tgt_place not in places:
                problems.append(f"{tag}: goto '{tgt_place}' 不存在")
        if not tgt_scene and not tgt_place and "check" not in ch and "combat" not in sc:
            problems.append(f"{tag}: 没有去向（既无 goto/goto_scene 也无 check）")
        # 判定块
        ck = ch.get("check")
        if ck:
            for key in ("success", "fail", "crit"):
                if key in ck:
                    referenced.add(ck[key])
                    if ck[key] and ck[key] not in scenes:
                        problems.append(f"{tag}: check.{key} '{ck[key]}' 不存在")
            if "dc" not in ck or "attr" not in ck:
                problems.append(f"{tag}: check 缺 attr/dc")
        # 样式信息
        if not ck and ("risk" not in ch or "tendency" not in ch):
            problems.append(f"{tag}: 缺 risk/tendency（或改带 check）")
        # do 的键
        for k2 in (ch.get("do") or {}):
            if k2 not in VALID_EFFECTS:
                problems.append(f"{tag}: do 里有未知键 '{k2}'")

# 入口场景：place 在 world 里、when 为空或只依赖 flag 允许；简单判：没人引用的场景也可能靠 when 触发
print("\n=== 每个场景 ===")
short = []
for sid, sc in scenes.items():
    n = sum(len(l.get("t", "")) for l in sc.get("lines", []))
    chs = len(sc.get("choices", []))
    flag = "  ←无人引用" if sid not in referenced and len(sc.get("when", {})) == 0 else ""
    print(f"  {sid:<18} {srcfile[sid]:<18} {n:>4} 字  {chs} 选项{flag}")
    limit = 110 if str(sc.get("kind", "")) == "ambient" else 600
    if n < limit:
        short.append((sid, n))

print("\n=== 结论 ===")
if problems:
    print("问题 %d 条：" % len(problems))
    for p in problems:
        print("  !", p)
else:
    print("数据完整性：通过")

print("\n字数不达标的场景：%d / %d（剧情 600、日常 110）" % (len(short), len(scenes)))
print("  最短五个：", sorted(short, key=lambda x: x[1])[:5])
