# -*- coding: utf-8 -*-
"""从 Salvor DEEP 提取真正能用的东西：像素字体、shader 源码、瓦片尺寸。"""
import io
import os
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

import UnityPy

SRC = r"C:\Users\31781\Desktop\游戏\Salvor DEEP\Salvor DEEP_Data"
OUT = r"D:\dswork\边境公会\art\ref"
os.makedirs(OUT, exist_ok=True)

FILES = ["sharedassets0.assets", "resources.assets", "globalgamemanagers.assets"]


def scan():
    fonts = []
    shaders = []
    sprites = []
    for fn in FILES:
        p = os.path.join(SRC, fn)
        if not os.path.exists(p):
            continue
        env = UnityPy.load(p)
        for obj in env.objects:
            t = obj.type.name
            try:
                if t == "Font":
                    d = obj.read()
                    nm = getattr(d, "m_Name", "?")
                    fd = getattr(d, "m_FontData", None)
                    if isinstance(fd, list):
                        fd = bytes(fd)
                    fonts.append((nm, fd, fn))
                elif t == "Shader":
                    d = obj.read()
                    nm = getattr(d, "m_Name", "?")
                    shaders.append((nm, d, fn))
                elif t == "Sprite":
                    d = obj.read()
                    sprites.append((getattr(d, "m_Name", "?"), d))
            except Exception:
                pass
    return fonts, shaders, sprites


def main():
    fonts, shaders, sprites = scan()

    print("=== 字体 ===")
    for nm, fd, fn in fonts:
        if isinstance(fd, list):
            fd = bytes(fd)
        size = len(fd) if fd else 0
        print(f"  {nm:<40} {size} 字节  ({fn})")
        if fd and size > 2000:
            head = bytes(fd[:4])
            ext = ".otf" if head == b"OTTO" else (".ttf" if head in (b"\x00\x01\x00\x00", b"true") else ".bin")
            safe = "".join(c if c.isalnum() or c in "-_ " else "_" for c in nm).strip()
            path = os.path.join(OUT, safe + ext)
            with open(path, "wb") as f:
                f.write(fd)
            print("    -> 已导出", path)

    print("\n=== Shader 名单 ===")
    for nm, d, fn in shaders:
        print("  ", nm)

    # 试着把 shader 源码捞出来
    print("\n=== Shader 源码尝试 ===")
    got = 0
    for nm, d, fn in shaders:
        try:
            # UnityPy 里 Shader 的源码通常在 m_ParsedForm 或 m_Script
            txt = None
            for attr in ("m_Script", "m_ShaderCode"):
                v = getattr(d, attr, None)
                if isinstance(v, str) and len(v) > 200:
                    txt = v
                    break
            if txt is None:
                parsed = getattr(d, "m_ParsedForm", None)
                if parsed is not None:
                    try:
                        sub = getattr(parsed, "m_SubShaders", [])
                        chunks = []
                        for s in sub:
                            for p in getattr(s, "m_Passes", []):
                                for prg in getattr(p, "m_Programs", []):
                                    for k in ("m_VertexData", "m_FragmentData"):
                                        v = getattr(prg, k, None)
                                        if v:
                                            chunks.append(bytes(v))
                        if chunks:
                            txt = " | ".join(str(len(c)) for c in chunks)
                    except Exception:
                        pass
            if txt:
                got += 1
                print(f"  {nm}: {len(txt)} 字符")
                path = os.path.join(OUT, "shader_%s.txt" % nm.replace("/", "_")[:40])
                with open(path, "w", encoding="utf-8", errors="replace") as f:
                    f.write(txt)
        except Exception:
            pass
    print("  能拿到源码的 shader：", got)

    print("\n=== 精灵尺寸分布（前 25 大）===")
    info = []
    for nm, sp in sprites:
        try:
            r = sp.m_RD
            w = r.m_Texture.width if hasattr(r, "m_Texture") else 0
            info.append((nm, w))
        except Exception:
            pass
    for nm, w in info[:25]:
        print(f"  {nm[:44]:<46} {w}")


if __name__ == "__main__":
    main()
