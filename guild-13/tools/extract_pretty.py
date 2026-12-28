# -*- coding: utf-8 -*-
"""从用户文档里原样抽取「美化 / 排版 / 面板」相关的全部原文，单独成一份文件。

不改写、不概括：段落顺序、LaTeX 代码、标点全部照抄。
"""
import io
import re
import sys
import zipfile

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

SRC = r"C:\Users\31781\Downloads\关于我转生成为史莱姆同人文游 1.0.docx"
OUT = r"D:\dswork\边境公会\docs\文档原文_美化部分.md"

xml = zipfile.ZipFile(SRC).read("word/document.xml").decode("utf-8", "replace")
paras = re.findall(r"<w:p[ >].*?</w:p>", xml, re.S)
texts = []
for pa in paras:
    t = "".join(re.findall(r"<w:t[^>]*>(.*?)</w:t>", pa, re.S))
    t = (t.replace("&amp;", "&").replace("&lt;", "<").replace("&gt;", ">")
         .replace("&quot;", '"').replace("&apos;", "'"))
    texts.append(t)

# ---- 判断哪些段落属于"美化区"
KEY = re.compile(r"(排版|面板|fcolorbox|textcolor|array|规则线|色块|字号|换行|缩进|"
                 r"状态栏|直觉|行动选项|战斗轮次|战斗日志|创建面板|初始创建|美化|"
                 r"回合UI|UI）|界面|横幅|分隔线)")

# 段落级分块：遇到"标题型"段落就切一节
def is_heading(s):
    s = s.strip()
    if not s or len(s) > 46:
        return False
    if s.startswith("【") and s.endswith("】"):
        return True
    if re.match(r"^[一二三四五六七八九十]+、", s):
        return True
    if re.match(r"^第[一二三四五六七八九十]+阶段", s):
        return True
    if re.match(r"^\d+[\.\s、]", s) and len(s) < 40:
        return True
    if s.endswith("：") and len(s) < 30:
        return True
    return False

# 收集：每节 = (标题, 段落列表)
sections = []
cur_title = "（开头）"
cur = []
for t in texts:
    if is_heading(t):
        if cur:
            sections.append((cur_title, cur))
        cur_title = t.strip()
        cur = [t]
    else:
        cur.append(t)
if cur:
    sections.append((cur_title, cur))

# 挑出命中关键词的节
# 只留真正的"面板/排版"节：
#  标题本身像面板（【…面板】/【输入"…"】/第X阶段/排版/UI），或关键词密度够高
TITLE_PANEL = re.compile(r"(面板|排版|UI|结算|阶段|状态栏|行动选项|直觉|模板|简略版|完整版|启动|查看|打开|上帝视角|世界法则)")
picked = []
for title, body in sections:
    joined = "\n".join(body)
    hits = len(KEY.findall(joined))
    looks_like_panel = bool(TITLE_PANEL.search(title))
    if looks_like_panel and hits >= 2:
        picked.append((title, body, hits))
    elif hits >= 5:            # 关键词很密，即便标题不像也算
        picked.append((title, body, hits))

lines = []
lines.append("# 《转生史莱姆同人文游》原文 · 美化与排版部分\n")
lines.append("> 从 `关于我转生成为史莱姆同人文游 1.0.docx` 原样抽取，只挑与**界面美化、排版格式、面板设计**有关的段落。\n")
lines.append("> **未做任何改写**：段落顺序、标点、LaTeX 代码全部照抄；`$$ … $$` 里的就是原文的面板代码。\n")
lines.append("> 抽取脚本：`tools/extract_pretty.py`；共 %d 节。\n" % len(picked))
lines.append("\n**目录**\n")
for i, (title, _b, _h) in enumerate(picked, 1):
    lines.append("%d. %s" % (i, title.strip()))
lines.append("\n---\n")

for title, body, hits in picked:
    lines.append("\n## " + title.strip() + "\n")
    body2 = body
    if body2 and body2[0].strip() == title.strip():
        body2 = body2[1:]
    for p in body2:
        s = p.rstrip()
        # 原样保留：空段就是空行，非空段直接接下一行，不额外插空行——
        # 否则 $$ … $$ 里的 LaTeX 会被空行拆散，复制出去就跑不了。
        lines.append(s)

open(OUT, "w", encoding="utf-8").write("\n".join(lines))

n_chars = sum(len("".join(b)) for _, b, _ in picked)
print("抽出", len(picked), "节，约", n_chars, "字 ->", OUT)
print("\n命中的小节标题：")
for title, body, hits in picked:
    print(f"  [{hits:>2} 处关键词] {title[:40]}")
