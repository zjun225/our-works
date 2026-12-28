# -*- coding: utf-8 -*-
"""1-bit 抖动像素风素材生成器（参照 Salvor DEEP 的画风）。

做法：先用灰度作画 → 用 Bayer 4x4 有序抖动压成两色（黑/白）→ 需要时点一点强调色。
好处：明暗全靠点阵疏密，没有抗锯齿，放大照样干净。
"""
import math
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "mono")

BLACK = (10, 10, 12)
WHITE = (236, 236, 232)
ACCENT = (214, 132, 46)      # 唯一的一点暖色（参照原作那个小图标）

# Bayer 4x4
BAYER = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]


def bayer(x, y):
    return (BAYER[y % 4][x % 4] + 0.5) / 16.0


def dither(img_gray, threshold_bias=0.0):
    """灰度 → 1-bit，用有序抖动。"""
    w, h = img_gray.size
    px = img_gray.load()
    out = Image.new("RGB", (w, h), BLACK)
    op = out.load()
    for y in range(h):
        for x in range(w):
            g = px[x, y] / 255.0
            if g > bayer(x, y) + threshold_bias:
                op[x, y] = WHITE
    return out


def canvas(w, h, gray=0):
    img = Image.new("L", (w, h), gray)
    return img, ImageDraw.Draw(img)


def add_accent(img, points, color=ACCENT):
    out = img.copy()
    p = out.load()
    for (x, y) in points:
        if 0 <= x < out.width and 0 <= y < out.height:
            p[x, y] = color
    return out


def save(img, name, scale=4):
    path = os.path.join(OUT, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if scale > 1:
        img = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
    img.save(path)
    print("生成", os.path.relpath(path, ROOT), img.size)


# ---------------------------------------------------------------- 背景

def bg_guild(w=320, h=180):
    g, d = canvas(w, h, 0)                 # 纯黑底
    d.rectangle([0, 0, w, 96], fill=255)   # 后墙纯白
    d.rectangle([0, 96, w, h], fill=0)     # 地板纯黑
    # 墙与地之间一条抖动过渡带
    for i in range(10):
        d.line([(0, 92 + i), (w, 92 + i)], fill=int(255 * (1 - i / 10.0)))
    # 窗：黑框 + 白玻璃，边框纯黑
    d.rectangle([18, 16, 60, 66], fill=0)
    d.rectangle([21, 19, 57, 63], fill=255)
    d.line([(39, 19), (39, 63)], fill=0)
    d.line([(21, 41), (57, 41)], fill=0)
    # 窗光：地板上的一块白
    d.polygon([(21, 66), (57, 66), (104, 96), (66, 96)], fill=255)
    # 委托板
    d.rectangle([102, 18, 198, 80], fill=0)
    d.rectangle([106, 22, 194, 76], fill=255)
    for i in range(6):
        px = 112 + (i % 3) * 27
        py = 28 + (i // 3) * 20
        d.rectangle([px, py, px + 20, py + 14], fill=0)
        d.rectangle([px + 2, py + 2, px + 18, py + 12], fill=255)
    # 书架：黑框白格
    d.rectangle([248, 14, 306, 86], fill=0)
    for row in range(4):
        yy = 20 + row * 17
        d.rectangle([252, yy, 302, yy + 13], fill=255)
        for bx in range(254, 300, 7):
            if (bx + row) % 2 == 0:
                d.rectangle([bx, yy + 2, bx + 4, yy + 13], fill=0)
    # 柜台：上白下黑，中间一条抖动
    d.rectangle([40, 104, 280, 124], fill=255)
    d.rectangle([40, 124, 280, 148], fill=0)
    for i in range(6):
        d.line([(40, 124 + i), (280, 124 + i)], fill=int(255 * (1 - i / 6.0)))
    d.rectangle([40, 104, 280, 148], outline=0)
    # 册子与铜牌（白）
    d.rectangle([150, 92, 182, 104], fill=0)
    d.rectangle([152, 94, 180, 102], fill=255)
    d.rectangle([205, 92, 213, 104], fill=0)
    d.rectangle([207, 94, 211, 102], fill=255)
    # 灯：白焰
    d.rectangle([92, 86, 100, 104], fill=0)
    d.polygon([(88, 92), (96, 80), (104, 92)], fill=255)
    img = dither(g)
    return add_accent(img, [(96, 88), (96, 89), (95, 90), (97, 90)])


def bg_forest(w=320, h=180):
    g, d = canvas(w, h, 0)
    for i in range(0, 70, 2):
        d.line([(0, i), (w, i)], fill=min(255, 70 + i * 2))
    d.rectangle([0, 70, w, h], fill=0)
    rnd = random.Random(7)
    for i in range(9):
        x = 6 + i * 37 + rnd.randrange(-6, 6)
        th = rnd.randrange(60, 112)
        tw = rnd.randrange(6, 11)
        d.rectangle([x, h - th, x + tw, h], fill=18)
        for k in range(4):
            r = rnd.randrange(12, 21)
            cy = h - th + rnd.randrange(-8, 12) - k * 6
            fill = [0, 90, 220][k % 3]
            d.ellipse([x + tw // 2 - r, cy - r, x + tw // 2 + r, cy + r], fill=fill)
    # 小路
    d.polygon([(138, h), (172, h), (166, 120), (150, 120)], fill=255)
    d.polygon([(146, 120), (164, 120), (161, 96), (151, 96)], fill=255)
    # 光斑
    d.ellipse([120, 20, 180, 60], fill=255)
    return dither(g)


def bg_maze(w=320, h=180):
    g, d = canvas(w, h, 0)
    d.rectangle([0, 0, w, 112], fill=255)
    for y in range(0, 112, 14):
        off = 0 if (y // 14) % 2 == 0 else 16
        for x in range(-16, w, 32):
            d.rectangle([x + off, y, x + off + 30, y + 12], outline=0, width=2)
    d.rectangle([0, 112, w, h], fill=0)
    # 拱门（黑洞 + 亮边）
    d.ellipse([118, 18, 202, 122], fill=8)
    d.arc([118, 18, 202, 122], 180, 360, fill=210, width=3)
    # 火把
    torch_pts = []
    for tx in (58, 258):
        d.rectangle([tx, 62, tx + 6, 90], fill=24)
        d.rectangle([tx - 3, 52, tx + 9, 64], fill=255)
        for r in range(20, 6, -3):
            d.ellipse([tx + 3 - r, 58 - r, tx + 3 + r, 58 + r], outline=90)
        torch_pts += [(x, y) for x in range(tx - 2, tx + 9) for y in range(54, 62)]
    img = dither(g)
    return add_accent(img, torch_pts)


def bg_town(w=320, h=180):
    g, d = canvas(w, h, 0)
    for i in range(0, 92, 2):
        d.line([(0, i), (w, i)], fill=110 + (i % 60))
    # 远山
    d.polygon([(0, 92), (70, 54), (130, 92)], fill=96)
    d.polygon([(90, 92), (172, 46), (252, 92)], fill=78)
    d.polygon([(210, 92), (282, 60), (320, 92)], fill=64)
    d.rectangle([0, 92, w, h], fill=0)
    rnd = random.Random(3)
    for hx, hw, hh in [(28, 56, 48), (108, 46, 40), (198, 62, 52), (268, 42, 34)]:
        top = 92 - hh
        d.rectangle([hx, top, hx + hw, 92], fill=255)
        d.rectangle([hx, top, hx + hw, 92], outline=20)
        d.polygon([(hx - 6, top), (hx + hw // 2, top - 20), (hx + hw + 6, top)], fill=0)
        d.rectangle([hx + hw // 2 - 5, top + 10, hx + hw // 2 + 5, top + 22], fill=16)
    # 路
    d.polygon([(0, 150), (w, 138), (w, 168), (0, 176)], fill=255)
    img = dither(g)
    # 一扇亮着的窗
    return add_accent(img, [(x, y) for x in range(28 + 22, 28 + 34) for y in range(92 - 48 + 10, 92 - 48 + 22)])


# ---------------------------------------------------------------- 立绘（剪影 + 抖动阴影）

def portrait(kind="receptionist", expr="normal", w=80, h=112):
    g, d = canvas(w, h, 0)
    cx = 40

    if kind == "receptionist":
        hair, cloth = 140, 190
    elif kind == "adventurer":
        hair, cloth = 90, 110
    else:
        hair, cloth = 60, 150

    # 身体
    d.polygon([(14, h), (18, 80), (28, 72), (52, 72), (62, 80), (66, h)], fill=cloth, outline=255)
    # 领口
    d.polygon([(28, 72), (40, 88), (52, 72)], fill=40)
    # 脖子
    d.rectangle([34, 62, 46, 76], fill=28, outline=255)
    # 头
    d.ellipse([cx - 26, 13, cx + 26, 68], fill=34, outline=255)
    # 头发
    if kind == "receptionist":
        d.ellipse([cx - 28, 8, cx + 28, 44], fill=hair, outline=255)
        d.rectangle([cx - 28, 30, cx - 18, 76], fill=hair, outline=255)
        d.rectangle([cx + 18, 30, cx + 28, 76], fill=hair, outline=255)
    elif kind == "adventurer":
        d.ellipse([cx - 26, 10, cx + 26, 40], fill=hair, outline=255)
        d.rectangle([cx - 26, 20, cx + 26, 28], fill=210, outline=255)   # 护额带
    else:
        d.arc([cx - 26, 12, cx + 26, 70], 200, 340, fill=hair)
        d.polygon([(cx - 24, 44), (cx - 14, 40), (cx, 56), (cx + 14, 40), (cx + 24, 44),
                   (cx + 18, 70), (cx, 78), (cx - 18, 70)], fill=hair, outline=255)

    # 眼（黑块，靠留白点出高光）
    if expr == "smile":
        d.arc([cx - 16, 34, cx - 4, 44], 200, 340, fill=255, width=2)
        d.arc([cx + 4, 34, cx + 16, 44], 200, 340, fill=255, width=2)
    elif expr == "surprise":
        d.ellipse([cx - 16, 32, cx - 4, 46], fill=255)
        d.ellipse([cx + 4, 32, cx + 16, 46], fill=255)
        d.ellipse([cx - 13, 36, cx - 7, 44], fill=0)
        d.ellipse([cx + 7, 36, cx + 13, 44], fill=0)
    else:
        d.rectangle([cx - 15, 34, cx - 5, 45], fill=255)
        d.rectangle([cx + 5, 34, cx + 15, 45], fill=255)
        d.point((cx - 13, 36), fill=0)
        d.point((cx + 7, 36), fill=0)

    # 嘴
    if expr == "smile":
        d.arc([cx - 6, 48, cx + 6, 58], 20, 160, fill=255, width=2)
    elif expr == "surprise":
        d.ellipse([cx - 4, 50, cx + 4, 58], fill=255)
    else:
        d.line([(cx - 5, 54), (cx + 5, 54)], fill=255, width=2)

    return dither(g, threshold_bias=-0.06)


# ---------------------------------------------------------------- 俯视地图

def world_map(w=320, h=180):
    g, d = canvas(w, h, 20)
    # 地形：亮的地方是浅
    d.ellipse([60, 40, 200, 150], fill=70)
    rnd = random.Random(11)
    for i in range(70):
        x = rnd.randrange(20, 300)
        y = rnd.randrange(20, 160)
        r = rnd.randrange(3, 9)
        d.ellipse([x - r, y - r, x + r, y + r], fill=rnd.randrange(30, 90))
    # 河
    d.line([(0, 128), (60, 118), (120, 132), (190, 116), (260, 124), (320, 110)], fill=200, width=3)
    # 山
    for mx, my in [(200, 44), (232, 36), (264, 46), (288, 38)]:
        d.polygon([(mx - 14, my + 12), (mx, my - 12), (mx + 14, my + 12)], fill=255, outline=20)
        d.line([(mx - 6, my + 2), (mx, my - 12)], fill=60)
    # 镇子
    d.rectangle([96, 82, 134, 104], fill=255, outline=20)
    d.polygon([(94, 82), (115, 66), (136, 82)], fill=255, outline=20)
    # 迷宫入口
    d.ellipse([242, 94, 278, 122], fill=0, outline=255, width=2)
    # 路
    d.line([(115, 104), (115, 126)], fill=190, width=1)
    d.line([(136, 92), (198, 72)], fill=190, width=1)
    d.line([(96, 92), (40, 110)], fill=190, width=1)
    img = dither(g)
    # 城镇用强调色标出来
    return add_accent(img, [(x, y) for x in range(96, 135) for y in range(82, 105)
                            if (x + y) % 3 == 0])


def main():
    save(bg_guild(), "bg/guild_hall.png", scale=1)
    save(bg_forest(), "bg/forest.png", scale=1)
    save(bg_maze(), "bg/maze.png", scale=1)
    save(bg_town(), "bg/town.png", scale=1)
    save(world_map(), "bg/world_map.png", scale=1)
    for kind in ("receptionist", "adventurer", "smith"):
        for expr in ("normal", "smile", "surprise"):
            save(portrait(kind, expr), "portraits/%s_%s.png" % (kind, expr), scale=3)


if __name__ == "__main__":
    main()
