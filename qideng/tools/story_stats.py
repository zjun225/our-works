# -*- coding: utf-8 -*-
"""统计剧情进度（只算正文行，不含选项文字，与浏览器里看到的字数一致）。

用法：python tools/story_stats.py
"""
import re, os, sys, io

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STORY = os.path.join(ROOT, "src", "03a-story.js")
src = open(STORY, encoding="utf-8").read()

ids = [m.group(1) for m in re.finditer(r"(?m)^\s{2}([A-Za-z_][\w]*): \{", src)]

def block_of(sid):
    m = re.search(r"(?m)^\s{2}" + sid + r": \{", src)
    i = src.index("{", m.start())
    depth, j = 0, i
    while j < len(src):
        if src[j] == "{":
            depth += 1
        elif src[j] == "}":
            depth -= 1
            if depth == 0:
                break
        j += 1
    return src[i:j + 1]

rows = []
for sid in ids:
    blk = block_of(sid)
    # 只取 lines: [ ... ] 之间的字符串
    lm = re.search(r"lines:\s*\[", blk)
    text = ""
    if lm:
        k = lm.end() - 1
        depth = 0
        j = k
        while j < len(blk):
            if blk[j] == "[":
                depth += 1
            elif blk[j] == "]":
                depth -= 1
                if depth == 0:
                    break
            j += 1
        arr = blk[k:j + 1]
        # lines 里可能是双引号也可能是单引号（脚本追加时用 repr 生成）
        text = ""
        for m in re.finditer(r"\"([^\"]*)\"|'([^']*)'", arr):
            text += m.group(1) or m.group(2) or ""
    act = re.search(r"act:\s*(\d)", blk)
    place = re.search(r'place:\s*"([^"]+)"', blk)
    opts = len(re.findall(r"\{ t:", blk))
    rows.append({
        "id": sid,
        "act": int(act.group(1)) if act else 0,
        "place": place.group(1) if place else "?",
        "chars": len(text),
        "opts": opts,
    })

total = sum(r["chars"] for r in rows)
avg = round(total / max(1, len(rows)))
ok600 = sum(1 for r in rows if r["chars"] >= 600)
ok450 = sum(1 for r in rows if r["chars"] >= 450)
ok300 = sum(1 for r in rows if r["chars"] >= 300)

print(f"场景数     {len(rows)}")
print(f"正文字数   {total}（只算叙述行）")
print(f"平均每场   {avg} 字")
print(f"达标分布   ≥600: {ok600} 场 · ≥450: {ok450} 场 · ≥300: {ok300} 场 · <300: {len(rows)-ok300} 场")
print(f"选项数     {sum(r['opts'] for r in rows)}")
print(f"覆盖地点   {len(set(r['place'] for r in rows))}")
print("按幕       " + " ".join(f"第{a}幕:{sum(1 for r in rows if r['act']==a)}" for a in range(1, 6)))
print()
print("v3 目标    200 场景 / 150000 字（750 字/场）")
print(f"当前完成   场景 {len(rows)/200*100:.0f}% · 字数 {total/150000*100:.1f}%")
print(f"还需       {max(0,200-len(rows))} 场，{max(0,150000-total)} 字")
print()
print("最薄的十场（按字数，下一轮优先）：")
for r in sorted(rows, key=lambda x: x["chars"])[:10]:
    print(f"  {r['id']:<14} {r['chars']:>4} 字  {r['place']}")
print()
print("最厚的五场：")
for r in sorted(rows, key=lambda x: -x["chars"])[:5]:
    print(f"  {r['id']:<14} {r['chars']:>4} 字  {r['place']}")
