# -*- coding: utf-8 -*-
"""文本体检（只读）：把试玩反馈里"AI 味 / 车轱辘 / 串味 / 选了没回应"变成数字。

输出：docs/文本体检_20261124.md
"""
import io
import json
import glob
import os
import re
import sys
from collections import Counter

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

ROOT = r"D:\dswork\边境公会"
OUT = os.path.join(ROOT, "docs", "文本体检_20261124.md")

scenes = {}
srcfile = {}
for f in sorted(glob.glob(os.path.join(ROOT, "data", "story", "*.json"))):
    for sid, sc in json.load(open(f, encoding="utf-8")).items():
        scenes[sid] = sc
        srcfile[sid] = os.path.basename(f)

lines = []          # (sid, idx, speaker, text, has_when, kind)
for sid, sc in scenes.items():
    for i, ln in enumerate(sc.get("lines", [])):
        lines.append((sid, i, str(ln.get("s", "")), str(ln.get("t", "")),
                      bool(ln.get("when")), str(sc.get("kind", ""))))

body = [t for *_, t, _w, k in [(x[0], x[1], x[2], x[3], x[4], x[5]) for x in lines] if k != "ambient"] \
    if False else [x[3] for x in lines if x[5] != "ambient"]
allt = "".join(body)
n_lines = len([1 for x in lines if x[5] != "ambient"])

rep = []
rep.append("# 文本体检报告（2026-11-24）\n")
rep.append("只读统计，针对试玩反馈：AI 味 / 车轱辘话 / 串味 / 选了没回应。\n")
rep.append(f"- 剧情场次：{len([1 for s in scenes.values() if s.get('kind') != 'ambient'])} 场；"
           f"计入统计的行：{n_lines} 行；正文 {len(allt)} 字\n")

# ---- 1. 选项即时回应覆盖率 ----
# 读 flag 的「距离」：0=本场，1=选项要去的那场，2+=更远，9=全游戏都没人读
# 一个 flag 算「被读」，只要满足任一条：行级 when / 场景级 when / 委托的 accept_flag 或 done_flag /
# main.gd 里 GameState.flags.has(...) 的查询。别只看行级——那是上一版的口径错误。
_CODE = open(os.path.join(ROOT, "scripts", "main.gd"), encoding="utf-8").read()
_QUESTS = json.load(open(os.path.join(ROOT, "data", "quests.json"), encoding="utf-8"))


def _in_code(flag):
    return ('flags.has("%s")' % flag) in _CODE or ("flags.has('%s')" % flag) in _CODE


def _in_quests(flag):
    for q in _QUESTS.values():
        if q.get("accept_flag") == flag or q.get("done_flag") == flag:
            return True
    return False


def _when_hits(w, flag):
    if flag == w.get("flag") or flag == w.get("notFlag"):
        return True
    for k in ("flagsAny", "flagsAll"):
        if flag in (w.get(k) or []):
            return True
    return False


def readers(flag):
    where = []
    for sid2, sc2 in scenes.items():
        if _when_hits(sc2.get("when") or {}, flag):   # 场景级 when
            where.append(sid2)
            continue
        for ln in sc2.get("lines", []):
            if _when_hits(ln.get("when") or {}, flag):
                where.append(sid2)
                break
    if not where and (_in_code(flag) or _in_quests(flag)):
        return ["[code/quest]"]
    return where

dist = {0: 0, 1: 0, 2: 0, 9: 0}
total_choices = 0
far = []
for sid, sc in scenes.items():
    for i, ch in enumerate(sc.get("choices", [])):
        total_choices += 1
        eff = ch.get("do") or {}
        fl = ([eff["flag"]] if "flag" in eff else []) + (eff.get("flags", []) or [])
        if not fl:
            continue
        tgt = ch.get("goto_scene") or ch.get("goto") or ""
        best = 9
        for f2 in fl:
            for w in readers(f2):
                if w == sid:
                    best = min(best, 0)
                elif w == tgt:
                    best = min(best, 1)
                else:
                    best = min(best, 2)
        dist[best] += 1
        if best >= 2:
            far.append((sid, i + 1, fl[0], str(ch.get("t", ""))[:22], best))

rep.append("## 1. 选项的 flag 隔多久才被正文回应\n")
rep.append(f"- 选项总数 {total_choices}\n")
rep.append(f"- 本场就有回应：**{dist[0]}** 个\n")
rep.append(f"- 紧接下一场就有回应：**{dist[1]}** 个\n")
rep.append(f"- 隔了两场以上才有回应：**{dist[2]}** 个\n")
rep.append(f"- 全游戏没有任何条件行读它：**{dist[9]}** 个\n")
rep.append("\n隔得最远的二十个（这条最影响「选了没反应」的体感）：\n\n| 场景 | 选项 | flag | 距离 |\n|---|---|---|---|\n")
for sid, i, fl, t, b in far[:20]:
    lab = "从未被读" if b == 9 else "隔 ≥2 场"
    rep.append(f"| {sid} | {i}. {t} | `{fl}` | {lab} |\n")

# ---- 2. 填充词 ----
fillers = ["了一下", "的时候", "着", "地", "其实", "然后", "接着", "似乎", "好像", "某种", "仿佛"]
rep.append("\n## 2. 填充词 / 句式模板\n\n| 词 | 次数 | 每千字 |\n|---|---|---|\n")
for w in fillers:
    c = allt.count(w)
    if c:
        rep.append(f"| {w} | {c} | {c / max(1, len(allt)) * 1000:.1f} |\n")

# ---- 3. 起手句式 ----
starts = Counter()
for x in lines:
    t = x[3]
    if not t:
        continue
    if t.startswith("（") or t.startswith("("):
        starts["（心声）"] += 1
    elif x[2]:
        starts["对白"] += 1
    elif t.startswith("你"):
        starts["你…"] += 1
    else:
        starts["环境/其他"] += 1
total_lines = sum(starts.values())
rep.append("\n## 3. 行的类型分布（节奏是否单一）\n\n| 类型 | 行数 | 占比 |\n|---|---|---|\n")
for k, v in starts.most_common():
    rep.append(f"| {k} | {v} | {v / max(1,total_lines)*100:.0f}% |\n")

# ---- 4. 高频意象 ----
imagery = ["柜台上", "灯芯", "灰", "石板", "门口", "风声", "脚步声", "手", "指尖", "袖",
           "火", "锈", "绳", "纸", "木"]
rep.append("\n## 4. 高频意象（车轱辘话的源头）\n\n| 意象 | 次数 |\n|---|---|\n")
icount = sorted(((w, allt.count(w)) for w in imagery), key=lambda x: -x[1])
for w, c in icount:
    if c >= 8:
        rep.append(f"| {w} | {c} |\n")

# ---- 5. 串味词 ----
dialect = ["盘缠", "江湖", "衙门", "银两", "客栈", "镖", "秀才", "县令", "官府", "朝廷",
           "相公", "在下", "卑职", "草民", "姑娘", "丫头", "老爷", "银子"]
hits = [(w, allt.count(w)) for w in dialect if w in allt]
rep.append("\n## 5. 串味词（中式古风混进泰拉瑟）\n\n")
if hits:
    rep.append("| 词 | 次数 |\n|---|---|\n")
    for w, c in hits:
        rep.append(f"| {w} | {c} |\n")
else:
    rep.append("无\n")

# ---- 6. 每场收尾 ----
bad_end = 0
for sid, sc in scenes.items():
    ls = sc.get("lines", [])
    if not ls:
        continue
    last = str(ls[-1].get("t", ""))
    if last.startswith("（") or (ls[-1].get("s") == "你"):
        bad_end += 1
rep.append("\n## 6. 每场结尾是不是都用「（）心声」收\n\n")
rep.append(f"- 以心声结尾的场景：**{bad_end} / {len(scenes)}** 场"
           f"（{bad_end*100//max(1,len(scenes))}%）\n")

open(OUT, "w", encoding="utf-8").write("".join(rep))
print("已写出", OUT)
print("选项回应距离分布:", dist, "/ 总", total_choices)
print("行类型:", dict(starts))
print("串味词:", hits)
print("心声收尾:", bad_end, "/", len(scenes))
