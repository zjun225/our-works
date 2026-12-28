# -*- coding: utf-8 -*-
"""从 Salvor DEEP 导出参考素材：只导通用类（瓦片/UI/图标/雾/地图），不导角色插画。

导出到 art/ref/salvor/，附一份 manifest.csv 记录每个文件的来源与原始尺寸，
方便以后整体替换。
"""
import io
import os
import re
import sys
import csv

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

import UnityPy

SRC = r"C:\Users\31781\Desktop\游戏\Salvor DEEP\Salvor DEEP_Data"
OUT = r"D:\dswork\边境公会\art\ref\salvor"
os.makedirs(OUT, exist_ok=True)

FILES = ["sharedassets0.assets", "resources.assets", "globalgamemanagers.assets"]

# 只挑通用素材。故意排除角色/插画（很多是 2048 手绘，且内容不适合放进项目）
KEEP = re.compile(r"(tile|tileset|ui|icon|button|frame|panel|bar|arrow|cursor|"
                  r"fog|map|sign|symbol|logo|font|splash|grain|noise|texture|grad|"
                  r"dither|mask|border|window|menu)", re.I)
SKIP = re.compile(r"(lvl\d|blink|breath|sway|jiggle|grope|nude|drip|concern|sketch|"
                  r"character|char_|portrait|girl|goaty|solo)", re.I)

rows = []
seen = set()


def safe_name(n):
    n = re.sub(r"[^\w\-. ]+", "_", n).strip()
    return n[:70] or "unnamed"


def main():
    total = 0
    for fn in FILES:
        p = os.path.join(SRC, fn)
        if not os.path.exists(p):
            continue
        env = UnityPy.load(p)
        for obj in env.objects:
            if obj.type.name != "Texture2D":
                continue
            try:
                d = obj.read()
                nm = getattr(d, "m_Name", "")
                w = int(getattr(d, "m_Width", 0))
                h = int(getattr(d, "m_Height", 0))
                if not nm or w * h < 64:
                    continue
                if SKIP.search(nm) or not KEEP.search(nm):
                    continue
                key = (nm, w, h)
                if key in seen:
                    continue
                seen.add(key)
                img = d.image
                if img is None:
                    continue
                base = safe_name(nm)
                out = os.path.join(OUT, base + ".png")
                i = 1
                while os.path.exists(out):
                    out = os.path.join(OUT, "%s_%d.png" % (base, i))
                    i += 1
                img.save(out)
                rows.append({
                    "file": os.path.basename(out),
                    "unity_name": nm,
                    "width": w,
                    "height": h,
                    "source_assets": fn,
                    "note": "参考素材，来自 Salvor DEEP，正式发布前必须替换",
                })
                total += 1
            except Exception:
                continue

    with open(os.path.join(OUT, "manifest.csv"), "w", encoding="utf-8-sig", newline="") as f:
        w = csv.DictWriter(f, fieldnames=["file", "unity_name", "width", "height", "source_assets", "note"])
        w.writeheader()
        w.writerows(rows)
    print("导出通用素材 %d 个 -> %s" % (total, OUT))
    print("清单：manifest.csv")


if __name__ == "__main__":
    main()
