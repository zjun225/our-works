# -*- coding: utf-8 -*-
"""把立绘拆成图层：底层（身体+头+头发）+ 眼睛层 + 嘴层。

这样一套图能出多个表情，也对应 Salvor DEEP 那种"分层插画"的做法
（它那些 LVL2_Blink / LVL3_Eyes_Only 就是图层）。
"""
import io
import math
import os
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "mono", "portraits_stacked")

INK = (30, 26, 32)
W, H = 80, 112
CX = 40

SKIN = (238, 202, 168)
SKIN_S = (204, 162, 130)
WHITE = (248, 244, 236)

BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def bayer(x, y):
    return (BAYER[y % 4][x % 4] + 0.5) / 16.0


def dither_alpha(img):
    """把灰度当透明度做抖动，边缘不糊。"""
    w, h = img.size
    px = img.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    op = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            lum = (r + g + b) / 3 / 255.0
            if lum > bayer(x, y):
                op[x, y] = (WHITE[0], WHITE[1], WHITE[2], 255)
            else:
                op[x, y] = (INK[0], INK[1], INK[2], 255)
    return out


def new_layer():
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def base_layer(kind="receptionist"):
    """身体 + 头 + 头发 + 脖子，没有五官。"""
    im, d = new_layer()
    pal = {
        "receptionist": dict(hair=(132, 92, 56), hl=(176, 130, 80), cloth=(58, 76, 112), trim=(208, 172, 96)),
        "adventurer": dict(hair=(86, 60, 40), hl=(122, 88, 58), cloth=(92, 74, 52), trim=(150, 112, 66)),
        "smith": dict(hair=(62, 48, 42), hl=(96, 76, 66), cloth=(116, 66, 46), trim=(92, 88, 86)),
    }[kind]

    # 身体
    if kind == "smith":
        body = [(10, H), (16, 78), (28, 70), (52, 70), (64, 78), (70, H)]
    else:
        body = [(15, H), (19, 78), (29, 71), (51, 71), (61, 78), (65, H)]
    d.polygon(body, fill=INK + (255,))
    d.polygon([(p[0], p[1]) for p in body], fill=pal["cloth"] + (255,))
    d.polygon([(body[1][0], body[1][1]), (29, 71), (40, 76), (40, H), (body[0][0], H)],
              fill=tuple(min(255, c + 26) for c in pal["cloth"]) + (255,))
    # 领口
    d.polygon([(29, 71), (40, 88), (51, 71)], fill=(242, 238, 230, 255))
    if kind == "receptionist":
        d.polygon([(35, 84), (45, 84), (45, 92), (35, 92)], fill=pal["trim"] + (255,))
    # 脖子
    d.rectangle([34, 62, 46, 78], fill=SKIN + (255,))
    d.rectangle([34, 62, 46, 70], fill=SKIN_S + (255,))
    # 头
    d.ellipse([CX - 26, 12, CX + 26, 68], fill=SKIN + (255,))
    d.arc([CX - 23, 34, CX + 23, 66], 20, 160, fill=SKIN_S + (255,))
    # 头发
    if kind == "receptionist":
        d.ellipse([CX - 28, 6, CX + 28, 44], fill=pal["hair"] + (255,))
        d.rectangle([CX - 28, 28, CX - 18, 78], fill=pal["hair"] + (255,))
        d.rectangle([CX + 18, 28, CX + 28, 78], fill=pal["hair"] + (255,))
        d.polygon([(CX - 22, 18), (CX - 6, 12), (CX - 8, 36), (CX - 18, 34)], fill=pal["hair"] + (255,))
        d.polygon([(CX - 8, 12), (CX + 8, 12), (CX + 4, 38), (CX - 4, 34)], fill=pal["hair"] + (255,))
        d.polygon([(CX + 6, 13), (CX + 22, 20), (CX + 18, 34), (CX + 8, 38)], fill=pal["hair"] + (255,))
        d.line([(CX - 18, 18), (CX - 10, 28)], fill=pal["hl"] + (255,), width=2)
        d.line([(CX + 10, 18), (CX + 16, 28)], fill=pal["hl"] + (255,), width=2)
    elif kind == "adventurer":
        d.ellipse([CX - 26, 10, CX + 26, 40], fill=pal["hair"] + (255,))
        d.rectangle([CX - 26, 20, CX + 26, 28], fill=(122, 62, 52, 255))
        d.rectangle([CX - 4, 19, CX + 4, 29], fill=(150, 116, 70, 255))
    else:
        d.polygon([(CX - 24, 44), (CX - 14, 40), (CX, 56), (CX + 14, 40), (CX + 24, 44),
                   (CX + 18, 70), (CX, 78), (CX - 18, 70)], fill=pal["hair"] + (255,))
        d.arc([CX - 25, 12, CX + 25, 46], 200, 340, fill=pal["hair"] + (255,))
    return dither_alpha(im)


def eyes_layer(expr="normal"):
    """只有眼睛。"""
    im, d = new_layer()
    ey = 45
    if expr == "smile":
        for ex in (CX - 10, CX + 10):
            d.arc([ex - 6, ey - 6, ex + 6, ey + 3], 200, 340, fill=WHITE + (255,), width=2)
    elif expr == "surprise":
        for ex in (CX - 10, CX + 10):
            d.ellipse([ex - 6, ey - 7, ex + 6, ey + 7], fill=WHITE + (255,))
            d.ellipse([ex - 3, ey - 3, ex + 3, ey + 4], fill=INK + (255,))
    else:
        for ex in (CX - 10, CX + 10):
            d.rectangle([ex - 6, ey - 6, ex + 6, ey + 5], fill=WHITE + (255,))
            d.rectangle([ex - 3, ey - 4, ex + 3, ey + 4], fill=INK + (255,))
            d.point((ex - 2, ey - 3), fill=(255, 255, 255, 255))
    # 眉
    d.line([(CX - 15, ey - 12), (CX - 5, ey - 11)], fill=INK + (255,), width=2)
    d.line([(CX + 5, ey - 11), (CX + 15, ey - 12)], fill=INK + (255,), width=2)
    return dither_alpha(im)


def mouth_layer(expr="normal"):
    im, d = new_layer()
    my = 60
    if expr == "smile":
        d.arc([CX - 5, my - 2, CX + 5, my + 6], 20, 160, fill=INK + (255,), width=2)
    elif expr == "surprise":
        d.ellipse([CX - 3, my, CX + 3, my + 7], fill=INK + (255,))
    else:
        d.line([(CX - 5, my + 2), (CX + 5, my + 2)], fill=INK + (255,), width=2)
    return dither_alpha(im)


def main():
    os.makedirs(OUT, exist_ok=True)
    for kind in ("receptionist", "adventurer", "smith"):
        d = os.path.join(OUT, kind)
        os.makedirs(d, exist_ok=True)
        base_layer(kind).save(os.path.join(d, "base.png"))
        for e in ("normal", "smile", "surprise"):
            eyes_layer(e).save(os.path.join(d, "eyes_%s.png" % e))
            mouth_layer(e).save(os.path.join(d, "mouth_%s.png" % e))
        print("生成", kind, "：base + 3 眼睛 + 3 嘴")


if __name__ == "__main__":
    main()
