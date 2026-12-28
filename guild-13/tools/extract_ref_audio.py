# -*- coding: utf-8 -*-
"""导出 Salvor DEEP 的音频，作为占位素材（个人实验项目使用）。

输出 art/ref/salvor/audio/<名字>.wav（Unity 里是 FSB/原始 PCM，UnityPy 能给 wav）
+ manifest 记录时长与来源。
"""
import io
import os
import sys
import csv

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

import UnityPy

SRC = r"C:\Users\31781\Desktop\游戏\Salvor DEEP\Salvor DEEP_Data"
OUT = r"D:\dswork\边境公会\art\ref\salvor\audio"
os.makedirs(OUT, exist_ok=True)

FILES = ["sharedassets0.assets", "resources.assets"]

rows = []


def main():
    n = 0
    for fn in FILES:
        p = os.path.join(SRC, fn)
        if not os.path.exists(p):
            continue
        env = UnityPy.load(p)
        for obj in env.objects:
            if obj.type.name != "AudioClip":
                continue
            try:
                d = obj.read()
                nm = getattr(d, "m_Name", "") or "clip_%d" % n
                safe = "".join(c if c.isalnum() or c in "-_ " else "_" for c in nm).strip()[:60]
                if not safe:
                    safe = "clip_%d" % n
                samples = d.samples
                if not samples:
                    continue
                # samples: {name: bytes}
                for k, data in samples.items():
                    name = safe if len(samples) == 1 else "%s_%s" % (safe, k)
                    name = name.replace(".resS", "")
                    ext = ".wav" if isinstance(data, bytes) and data[:4] == b"RIFF" else ".bin"
                    out = os.path.join(OUT, name + ext)
                    with open(out, "wb") as f:
                        f.write(data)
                    rows.append({"file": os.path.basename(out), "unity_name": nm,
                                 "bytes": len(data) if isinstance(data, bytes) else 0,
                                 "source": fn})
                    n += 1
            except Exception:
                continue

    with open(os.path.join(OUT, "manifest.csv"), "w", encoding="utf-8-sig", newline="") as f:
        w = csv.DictWriter(f, fieldnames=["file", "unity_name", "bytes", "source"])
        w.writeheader()
        w.writerows(rows)
    print("导出音频 %d 个 -> %s" % (n, OUT))


if __name__ == "__main__":
    main()
