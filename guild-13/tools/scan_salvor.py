# -*- coding: utf-8 -*-
"""清点 Salvor DEEP 的资源：列出所有资产（类型、名字、尺寸）。"""
import io
import os
import sys
import collections

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

import UnityPy

ROOT = r"C:\Users\31781\Desktop\游戏\Salvor DEEP\Salvor DEEP_Data"
TARGETS = [
    os.path.join(ROOT, "sharedassets0.assets"),
    os.path.join(ROOT, "resources.assets"),
    os.path.join(ROOT, "globalgamemanagers.assets"),
]

types = collections.Counter()
tex = []       # (名字, 宽, 高)
fonts = []
audio = []
texts = []
materials = []
shaders = []

for path in TARGETS:
    if not os.path.exists(path):
        print("跳过（不存在）：", os.path.basename(path))
        continue
    print("\n=== " + os.path.basename(path) + " ===")
    env = UnityPy.load(path)
    n = 0
    for obj in env.objects:
        t = obj.type.name
        types[t] += 1
        n += 1
        try:
            if t == "Texture2D":
                d = obj.read()
                nm = getattr(d, "m_Name", "?")
                w = getattr(d, "m_Width", 0)
                h = getattr(d, "m_Height", 0)
                tex.append((nm, w, h))
            elif t in ("Font", "MonoBehaviour"):
                if t == "Font":
                    d = obj.read()
                    fonts.append(getattr(d, "m_Name", "?"))
            elif t == "AudioClip":
                d = obj.read()
                audio.append(getattr(d, "m_Name", "?"))
            elif t == "TextAsset":
                d = obj.read()
                texts.append((getattr(d, "m_Name", "?"), len(getattr(d, "m_Script", "") or "")))
            elif t == "Material":
                d = obj.read()
                materials.append(getattr(d, "m_Name", "?"))
            elif t == "Shader":
                d = obj.read()
                shaders.append(getattr(d, "m_Name", "?"))
        except Exception as e:
            pass
    print("对象数：", n)

print("\n=== 资产类型统计 ===")
for k, v in types.most_common(20):
    print(f"  {k:<26} {v}")

print("\n=== 贴图（共 %d）===" % len(tex))
for nm, w, h in sorted(tex, key=lambda x: -(x[1] * x[2]))[:40]:
    print(f"  {nm[:40]:<42} {w}x{h}")

print("\n=== 字体（%d）===" % len(fonts))
for f in fonts[:20]:
    print("  ", f)

print("\n=== 音频（%d）===" % len(audio))
for a in audio[:25]:
    print("  ", a)

print("\n=== 文本资源（%d）===" % len(texts))
for nm, ln in texts[:25]:
    print(f"  {nm[:46]:<48} {ln} 字符")

print("\n=== 材质（%d）===" % len(materials))
for m in materials[:20]:
    print("  ", m)

print("\n=== Shader（%d）===" % len(shaders))
for s in shaders[:20]:
    print("  ", s)
