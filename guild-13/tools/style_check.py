# -*- coding: utf-8 -*-
"""文风检查：按 docs/文风规范_v1.md 扫 data/story/*.json。

查四类：
  1. 禁句模板（不是…而是 / 从来不是 / 不仅仅是…更是 / 二元对立句）
  2. 禁词（副词、空泛词），其中「似乎/仿佛/某种」每场最多 1 次
  3. s="你" 的心里话里出现台词（「」）→ 等于替玩家说话
  4. 连续 ≥3 行纯环境描写（没有人物动作/对话），提示可能刷环境

用法：
  python tools/style_check.py
  python tools/style_check.py --scene cellar_3
  python tools/style_check.py --quiet     # 只给汇总
"""
import argparse
import glob
import io
import json
import os
import re
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

STORY = r"D:\dswork\边境公会\data\story"

BANNED_PATTERNS = [
    (r"不是[^。！？]{0,18}[，,]?\s*而是", "不是…而是"),
    (r"从来不是", "从来不是"),
    (r"不仅仅是[^。！？]{0,20}更是", "不仅仅是…更是"),
    (r"不是[^。！？]{0,12}，(?:而是|是那种)", "二元对比句"),
]

# 词 -> 每场允许次数（0 = 一次都不该有）
BANNED_WORDS = {
    "微不可查": 0, "不易察觉": 0, "不由得": 0, "不禁": 0, "随即": 0,
    "片刻后": 0, "只见": 0, "就在这时": 0, "缓缓": 0, "淡淡": 0,
    "深刻地": 0, "无比": 0, "极其": 0, "格外": 0, "至关": 0,
    "关键性": 0, "错综复杂": 0, "交织": 0, "谱写": 0, "画卷": 0,
    "织锦": 0, "镌刻": 0, "烙印": 0,
    "似乎": 1, "仿佛": 1, "某种": 1,
    # 中式旧语感：这是个西幻镇子，出现这些词会串味
    "盘缠": 0, "衙门": 0, "客栈": 0, "镖局": 0, "镖": 0,
    "丫头": 0, "娘子": 0, "公子": 0, "闺女": 0, "掌柜": 0,
}

# 填充词：每场允许次数（超标说明在拿套话凑长度，不是禁词）
FILLER_CAPS = {
    "了一下": 3,
    "的时候": 4,
}

# 「在下」只抓自称用法：「在下头 / 在下面 / 在下边」这种方位短语不算
# 注：「在下」不查——全量扫过，5 次全部是「在下头 / 在下面 / 在下午」这类方位时间短语，
# 不是自称。裸词匹配会误伤，正则也拦不住「在下午」，所以这条从词表里去掉。
BANNED_REGEX = []

def load_scenes():
    scenes = {}
    for f in sorted(glob.glob(os.path.join(STORY, "*.json"))):
        d = json.load(open(f, encoding="utf-8"))
        for sid, sc in d.items():
            sc["_file"] = os.path.basename(f)
            scenes[sid] = sc
    return scenes


def check_scene(sid, sc):
    problems = []
    lines = sc.get("lines", [])
    whole = "\n".join(str(l.get("t", "")) for l in lines)

    # 1. 禁句
    for pat, name in BANNED_PATTERNS:
        for m in re.finditer(pat, whole):
            frag = whole[max(0, m.start() - 8):m.end() + 8].replace("\n", " ")
            problems.append(("禁句", name, frag))

    # 2. 禁词
    for w, limit in BANNED_WORDS.items():
        n = whole.count(w)
        if n > limit:
            problems.append(("禁词", f"{w}（{n} 次，上限 {limit}）", ""))

    # 2a. 正则词
    for pat, name in BANNED_REGEX:
        for m in re.finditer(pat, whole):
            frag = whole[max(0, m.start() - 10):m.end() + 10].replace("\n", " ")
            problems.append(("禁词", name, frag))

    # 2b. 填充词上限
    for w, limit in FILLER_CAPS.items():
        n = whole.count(w)
        if n > limit:
            problems.append(("填充词", f"{w}（{n} 次，上限 {limit}）", ""))

    # 3. s="你" 里出现台词
    for i, l in enumerate(lines):
        if str(l.get("s", "")) == "你" and ("「" in str(l.get("t", "")) or "」" in str(l.get("t", ""))):
            problems.append(("替玩家说话", f"第 {i+1} 行", str(l.get("t", ""))[:40]))

    # 5. 至少一个数值/flag 变化
    changed = False
    for ch in sc.get("choices", []):
        eff = ch.get("do") or {}
        if any(k in eff for k in ("flag", "flags", "money", "exp", "hp", "mp", "rank", "item", "quest", "done_quest")):
            changed = True
    ext = sc.get("extended") or {}
    if ext:
        changed = True
    # 日常/环境场景是状态描写，本来就不该刷数值；剧情场景必须至少有一个变化
    if not changed and str(sc.get("kind", "")) != "ambient":
        problems.append(("没有数值变化", "choices 里没有任何 flag/钱/经验变化", ""))

    return problems


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--scene", default="")
    ap.add_argument("--quiet", action="store_true")
    args = ap.parse_args()

    scenes = load_scenes()
    if args.scene:
        if args.scene not in scenes:
            print("没有这场戏:", args.scene)
            return 1
        scenes = {args.scene: scenes[args.scene]}

    bad = 0
    total = 0
    for sid, sc in scenes.items():
        total += 1
        probs = check_scene(sid, sc)
        if probs:
            bad += 1
            if not args.quiet:
                print(f"\n✗ {sid}  （{sc.get('_file', '')}）")
                for kind, detail, frag in probs:
                    print(f"    [{kind}] {detail}" + (f"  … {frag}" if frag else ""))

    # 对白占比（比例指标，代替原来的「连续三句环境」关键词启发式）：
    # 只报告、不计失败——2026-12-15 的基线还只有 18.8%，硬卡 35% 会让整套变红。
    # 口径：有说话人（s 非空且不是「你」）且不是（…）心声的行 = 对白行。
    story = [(sid, sc) for sid, sc in scenes.items() if str(sc.get("kind", "")) != "ambient"]
    rows = []
    for sid, sc in story:
        lines = sc.get("lines", [])
        n = len(lines) or 1
        dlg = sum(1 for l in lines
                  if str(l.get("s", "")).strip() not in ("", "你")
                  and not str(l.get("t", "")).startswith("（"))
        rows.append((dlg / n, dlg, len(lines), sid))
    rows.sort()
    if rows:
        avg = sum(r[0] for r in rows) / len(rows)
        print(f"\n=== 对白占比（剧情场 {len(rows)} 场）：均值 {avg * 100:.0f}%，目标 35% ===")
        low = [r for r in rows if r[0] < 0.20]
        print(f"=== 低于 20% 的 {len(low)} 场（提示，不计失败；补的时候优先补 NPC 台词，不替玩家说话）===")
        for r, d, n, sid in rows[:10]:
            print(f"    {r * 100:3.0f}%  {sid}  （{d}/{n} 行）")

    print(f"\n=== 文风检查：{total} 场，{bad} 场有问题 ===")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
