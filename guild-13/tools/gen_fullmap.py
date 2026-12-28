# -*- coding: utf-8 -*-
"""满屏 1-bit 俯视地图（仿 Salvor DEEP 的地图底）。

要点：
- 抖动是主要材质：不同密度代表不同地貌（不是只做过渡）
- 边缘粗糙：线条带随机抖动，不是完美圆弧
- 点阵字标签（只有英文/数字，中文交给 Godot 去叠）
"""
import io
import math
import os
import random
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "art", "mono", "bg")

BLACK = (10, 10, 12)
WHITE = (236, 236, 232)
ACCENT = (214, 132, 46)

BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

# 5x7 点阵字（只做大写、数字和几个符号）
FONT = {
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "B": ["11110", "10001", "11110", "10001", "10001", "10001", "11110"],
    "C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"],
    "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
    "E": ["11111", "10000", "11110", "10000", "10000", "10000", "11111"],
    "F": ["11111", "10000", "11110", "10000", "10000", "10000", "10000"],
    "G": ["01111", "10000", "10000", "10111", "10001", "10001", "01111"],
    "H": ["10001", "10001", "11111", "10001", "10001", "10001", "10001"],
    "I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
    "J": ["00111", "00010", "00010", "00010", "00010", "10010", "01100"],
    "K": ["10001", "10010", "11100", "10100", "10010", "10001", "10001"],
    "L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
    "M": ["10001", "11011", "10101", "10001", "10001", "10001", "10001"],
    "N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "P": ["11110", "10001", "11110", "10000", "10000", "10000", "10000"],
    "Q": ["01110", "10001", "10001", "10001", "10101", "10010", "01101"],
    "R": ["11110", "10001", "11110", "10100", "10010", "10001", "10001"],
    "S": ["01111", "10000", "01110", "00001", "00001", "10001", "01110"],
    "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
    "U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
    "V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
    "W": ["10001", "10001", "10001", "10101", "10101", "11011", "01010"],
    "X": ["10001", "01010", "00100", "00100", "00100", "01010", "10001"],
    "Y": ["10001", "01010", "00100", "00100", "00100", "00100", "00100"],
    "Z": ["11111", "00001", "00010", "00100", "01000", "10000", "11111"],
    "0": ["01110", "10011", "10101", "10101", "11001", "10001", "01110"],
    "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
    "2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
    "3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
    "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
    "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
    "6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"],
    "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
    "8": ["01110", "10001", "01110", "10001", "10001", "10001", "01110"],
    "9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
    "-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
    ".": ["00000", "00000", "00000", "00000", "00000", "01100", "01100"],
    ":": ["00000", "01100", "01100", "00000", "01100", "01100", "00000"],
    " ": ["00000", "00000", "00000", "00000", "00000", "00000", "00000"],
}


def text(d, x, y, s, color=1, scale=1):
    cx = x
    for ch in s.upper():
        g = FONT.get(ch)
        if g is None:
            cx += 6 * scale
            continue
        for ry, row in enumerate(g):
            for rx, bit in enumerate(row):
                if bit == "1":
                    for sy in range(scale):
                        for sx in range(scale):
                            d.point((cx + rx * scale + sx, y + ry * scale + sy), color)
        cx += 6 * scale


def bayer_tex(x, y, density):
    """密度 0..1 的抖动纹理：数值越大越亮。"""
    return 1 if density > (BAYER[y % 4][x % 4] + 0.5) / 16.0 else 0


def fill_tex(d, x0, y0, x1, y1, density, seed=0):
    rnd = random.Random(seed)
    for y in range(y0, y1):
        for x in range(x0, x1):
            dd = density + rnd.uniform(-0.04, 0.04)
            d.point((x, y), 1 if bayer_tex(x, y, dd) else 0)


def rough_line(d, x0, y0, x1, y1, color=0, jitter=0.6, width=1):
    """粗糙的手绘线：带垂直抖动。"""
    rnd = random.Random(int(x0 * 31 + y0 * 7 + x1 * 13))
    steps = int(max(abs(x1 - x0), abs(y1 - y0))) or 1
    for i in range(steps):
        t = i / steps
        x = x0 + (x1 - x0) * t
        y = y0 + (y1 - y0) * t
        off = rnd.uniform(-jitter, jitter)
        for w in range(width):
            d.point((int(x), int(y + off) + w), color)


def rough_blob(d, cx, cy, r, color=1, jitter=2.0, seed=0, width=0):
    """粗糙的圆/不规则块。"""
    rnd = random.Random(seed)
    pts = []
    for a in range(0, 360, 6):
        rr = r + rnd.uniform(-jitter, jitter)
        pts.append((cx + math.cos(math.radians(a)) * rr, cy + math.sin(math.radians(a)) * rr))
    if width == 0:
        d.polygon(pts, fill=color)
    else:
        pts.append(pts[0])
        for i in range(len(pts) - 1):
            rough_line(d, pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], color, 0.4, width)


def make_map(w=640, h=360, seed=7):
    img = Image.new("RGB", (w, h), BLACK)
    d = ImageDraw.Draw(img)
    # 工作画布：0=黑 1=白
    g = Image.new("1", (w, h), 0)
    gd = ImageDraw.Draw(g)

    # ---- 地底：深海（12% 密度，稀疏白点）
    fill_tex(gd, 0, 0, w, h, 0.08, seed=1)

    # ---- 大陆：中等密度（50% 棋盘）
    land = [(60, 300), (40, 240), (90, 190), (70, 130), (130, 90), (200, 70),
            (250, 110), (330, 90), (400, 120), (430, 190), (400, 260), (330, 300),
            (250, 280), (180, 320)]
    gd.polygon(land, fill=0)
    edge = land + [land[0]]
    for i in range(len(edge) - 1):
        pass
    # 用遮罩填纹理
    mask = Image.new("1", (w, h), 0)
    ImageDraw.Draw(mask).polygon(land, fill=1)
    tex = Image.new("1", (w, h), 0)
    td = ImageDraw.Draw(tex)
    fill_tex(td, 0, 0, w, h, 0.46, seed=2)
    g.paste(tex, (0, 0), mask)

    # ---- 高地：更密（85%）
    hi_mask = Image.new("1", (w, h), 0)
    ImageDraw.Draw(hi_mask).polygon([(200, 90), (300, 80), (360, 130), (300, 160), (210, 150)], fill=1)
    hi_tex = Image.new("1", (w, h), 0)
    fill_tex(ImageDraw.Draw(hi_tex), 0, 0, w, h, 0.86, seed=9)
    g.paste(hi_tex, (0, 0), hi_mask)

    # ---- 森林：点簇
    rnd = random.Random(seed)
    for _ in range(320):
        x = rnd.randrange(90, 210)
        y = rnd.randrange(150, 300)
        if mask.getpixel((x, y)) == 0:
            continue
        gd.point((x, y), 1)
        gd.point((x + 1, y), 1)
        gd.point((x, y + 1), 1)

    # ---- 河流：粗糙白线
    rnd_r = random.Random(21)
    for seg in [(70, 250, 140, 222), (150, 226, 214, 244), (214, 244, 286, 206), (296, 210, 356, 216)]:
        x0, y0, x1, y1 = seg
        n = 9
        for k in range(n):
            if k % 3 == 2:
                continue      # 断开，让它像河不像尺
            t0, t1 = k / n, (k + 0.7) / n
            rough_line(gd, x0 + (x1 - x0) * t0, y0 + (y1 - y0) * t0,
                       x0 + (x1 - x0) * t1, y0 + (y1 - y0) * t1, 1, 1.4, 1)

    # ---- 海岸线：粗糙白描边
    for i in range(len(edge) - 1):
        rough_line(gd, edge[i][0], edge[i][1], edge[i + 1][0], edge[i + 1][1], 1, 0.8, 1)

    # ---- 迷宫周围一圈密度渐变（越靠中心越黑，像"深度"）
    for r in range(30, 8, -3):
        dens = 0.30 + (30 - r) / 22.0 * 0.45
        circ = Image.new("1", (w, h), 0)
        cd = ImageDraw.Draw(circ)
        cd.ellipse([320 - r, 210 - r, 320 + r, 210 + r], outline=1)
        fill_tex(cd, 0, 0, 0, 0, dens)  # 占位，实际用下面的径向密度
        for a in range(0, 360, 4):
            for rr in range(r - 1, r + 1):
                x = int(320 + math.cos(math.radians(a)) * rr)
                y = int(210 + math.sin(math.radians(a)) * rr)
                if 0 <= x < w and 0 <= y < h and mask.getpixel((x, y)) == 0:
                    continue
                if 0 <= x < w and 0 <= y < h:
                    if bayer_tex(x, y, dens):
                        gd.point((x, y), 1)

    # ---- 城镇标记：白方块
    for (tx, ty) in [(150, 200)]:
        gd.rectangle([tx - 4, ty - 4, tx + 4, ty + 4], fill=1)
        gd.rectangle([tx - 2, ty - 2, tx + 2, ty + 2], fill=0)

    # ---- 迷宫入口：黑圆 + 白边
    rough_blob(gd, 320, 210, 12, 0, 1.5, seed=5)
    rough_blob(gd, 320, 210, 14, 1, 1.5, seed=5, width=1)

    # ---- 边框
    gd.rectangle([0, 0, w - 1, h - 1], outline=1)
    gd.rectangle([3, 3, w - 4, h - 4], outline=1)

    # ---- 点阵标签（带黑底，像原作）
    labels = [
        (96, 206, "GREYBRIDGE"),
        (386, 232, "DEEP"),
        (104, 150, "FOREST"),
        (212, 66, "HIGH PASS"),
        (60, 330, "1  KM"),
    ]
    for (lx, ly, s) in labels:
        tw = len(s) * 6
        gd.rectangle([lx - 2, ly - 2, lx + tw + 1, ly + 8], fill=0)
        gd.rectangle([lx - 2, ly - 2, lx + tw + 1, ly + 8], outline=1)
        text(gd, lx, ly, s, 1, 1)

    # 组合：把 1-bit 画布贴到 RGB
    px = g.load()
    out = Image.new("RGB", (w, h), BLACK)
    op = out.load()
    for y in range(h):
        for x in range(w):
            if px[x, y]:
                op[x, y] = WHITE

    # ---- 一点暖色：城镇标记
    for dy in range(-1, 2):
        for dx in range(-1, 2):
            op[150 + dx, 200 + dy] = ACCENT if (dx + dy) % 2 == 0 else op[150 + dx, 200 + dy]

    # ---- 暗角
    dd = ImageDraw.Draw(out)
    for i in range(26):
        v = int(255 * (1 - i / 26.0) * 0.28)
        dd.rectangle([i, i, w - 1 - i, h - 1 - i], outline=(v, v, v))
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    img = make_map()
    p = os.path.join(OUT, "full_map.png")
    img.save(p)
    print("生成", os.path.relpath(p, ROOT), img.size)


if __name__ == "__main__":
    main()
