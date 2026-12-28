# -*- coding: utf-8 -*-
"""用代码画像素风素材：背景、地图、立绘、面板。

原则：低分辨率作画 + 最近邻放大，颜色数控制在调色板里，加轮廓和抖动，不用渐变。
"""
import math
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "art")
SCALE = 4

# ---------------------------------------------------------------- 调色板
P = {
    "night":      (18, 22, 34),
    "wall_d":     (54, 44, 38),
    "wall":       (86, 70, 56),
    "wall_l":     (116, 96, 74),
    "wood_d":     (72, 48, 32),
    "wood":       (110, 74, 44),
    "wood_l":     (146, 104, 62),
    "paper":      (222, 208, 176),
    "paper_d":    (188, 170, 136),
    "gold":       (200, 160, 84),
    "gold_l":     (232, 200, 120),
    "ink":        (32, 28, 30),
    "skin":       (232, 196, 160),
    "skin_s":     (196, 152, 118),
    "hair":       (122, 82, 48),
    "hair_l":     (168, 120, 70),
    "cloth":      (58, 76, 108),
    "cloth_l":    (86, 110, 148),
    "red":        (150, 62, 52),
    "green_d":    (34, 54, 42),
    "green":      (52, 82, 58),
    "green_l":    (74, 112, 72),
    "stone_d":    (46, 50, 58),
    "stone":      (74, 80, 92),
    "stone_l":    (106, 114, 128),
    "water":      (44, 68, 96),
    "water_l":    (72, 108, 138),
    "fire":       (232, 148, 60),
    "fire_l":     (252, 208, 120),
    "white":      (240, 236, 224),
}


def new(w, h, col):
    img = Image.new("RGB", (w, h), col)
    return img, ImageDraw.Draw(img)


def speckle(d, w, h, col, n, seed, region=None):
    """随机噪点，模拟像素画的材质感。"""
    rnd = random.Random(seed)
    x0, y0, x1, y1 = region or (0, 0, w, h)
    for _ in range(n):
        x = rnd.randrange(x0, x1)
        y = rnd.randrange(y0, y1)
        d.point((x, y), fill=col)


def dither_band(d, x0, y0, x1, y1, c1, c2, axis="y", step=2):
    """两色交错抖动，做出"渐变"的像素感。"""
    if axis == "y":
        for y in range(y0, y1):
            if (y // step) % 2 == 0:
                d.line([(x0, y), (x1, y)], fill=c1)
            else:
                d.line([(x0, y), (x1, y)], fill=c2)
            for x in range(x0, x1, 2):
                if ((x + y) // step) % 2 == 0:
                    d.point((x, y), fill=c2 if (y // step) % 2 == 0 else c1)
    else:
        for x in range(x0, x1):
            if (x // step) % 2 == 0:
                d.line([(x, y0), (x, y1)], fill=c1)
            else:
                d.line([(x, y0), (x, y1)], fill=c2)


def save(img, name, scale=SCALE):
    os.makedirs(ART, exist_ok=True)
    path = os.path.join(ART, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if scale > 1:
        img = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
    img.save(path)
    print("生成", os.path.relpath(path, ROOT), img.size)


# ---------------------------------------------------------------- 背景

def bg_guild(w=320, h=180):
    img, d = new(w, h, P["wall"])
    # 后墙
    d.rectangle([0, 0, w, 96], fill=P["wall"])
    speckle(d, w, h, P["wall_l"], 900, 11, (0, 0, w, 96))
    speckle(d, w, h, P["wall_d"], 600, 12, (0, 0, w, 96))
    # 地板
    d.rectangle([0, 96, w, h], fill=P["wood"])
    for y in range(96, h, 6):
        d.line([(0, y), (w, y)], fill=P["wood_d"])
    speckle(d, w, h, P["wood_l"], 500, 13, (0, 96, w, h))
    # 墙裙
    d.rectangle([0, 92, w, 98], fill=P["wood_d"])
    # 左侧窗（光）
    d.rectangle([18, 18, 58, 66], fill=P["night"])
    d.rectangle([20, 20, 56, 64], fill=P["water_l"])
    d.line([(38, 20), (38, 64)], fill=P["wood_d"])
    d.line([(20, 42), (56, 42)], fill=P["wood_d"])
    d.polygon([(18, 66), (58, 66), (110, 96), (70, 96)], fill=(96, 118, 140))
    for i in range(0, 40, 2):
        d.line([(18 + i, 66), (70 + i, 96)], fill=(110, 132, 156))
    # 右侧书架
    d.rectangle([250, 14, 306, 84], fill=P["wood_d"])
    for row in range(4):
        yy = 20 + row * 16
        d.rectangle([254, yy, 302, yy + 12], fill=P["wood"])
        for bx in range(256, 300, 6):
            col = [P["red"], P["cloth"], P["green"], P["gold"]][(bx + row) % 4]
            d.rectangle([bx, yy + 2, bx + 4, yy + 12], fill=col)
            d.point((bx, yy + 2), fill=P["paper"])
    # 委托板
    d.rectangle([104, 20, 196, 78], fill=P["wood_d"])
    d.rectangle([107, 23, 193, 75], fill=P["paper_d"])
    rnd = random.Random(5)
    for i in range(7):
        px = 112 + (i % 3) * 27
        py = 27 + (i // 3) * 17
        d.rectangle([px, py, px + 20, py + 13], fill=P["paper"])
        for ln in range(3):
            d.line([(px + 3, py + 3 + ln * 3), (px + 17, py + 3 + ln * 3)], fill=(150, 140, 120))
    # 柜台
    d.rectangle([40, 104, 280, 126], fill=P["wood_l"])
    d.rectangle([40, 126, 280, 148], fill=P["wood"])
    d.line([(40, 104), (280, 104)], fill=P["wood_d"])
    d.line([(40, 126), (280, 126)], fill=P["wood_d"])
    speckle(d, w, h, P["wood_d"], 300, 21, (40, 104, 280, 148))
    # 柜台上的东西
    d.rectangle([150, 92, 182, 104], fill=P["paper_d"])   # 册子
    d.line([(150, 92), (182, 92)], fill=P["ink"])
    d.line([(166, 92), (166, 104)], fill=P["wood_d"])
    d.polygon([(206, 92), (214, 92), (212, 104), (208, 104)], fill=P["gold"])  # 铜牌
    d.point((210, 96), fill=P["gold_l"])
    # 灯
    d.rectangle([92, 86, 100, 104], fill=P["wood_d"])
    d.rectangle([88, 80, 104, 90], fill=P["fire"])
    d.rectangle([91, 82, 101, 88], fill=P["fire_l"])
    return img


def bg_forest(w=320, h=180):
    img, d = new(w, h, P["green_d"])
    dither_band(d, 0, 0, w, 70, P["green_l"], P["green"], step=3)
    d.rectangle([0, 70, w, h], fill=P["green_d"])
    dither_band(d, 0, 70, w, 110, P["green"], P["green_d"], step=4)
    d.rectangle([0, 140, w, h], fill=(44, 38, 30))
    speckle(d, w, h, (58, 50, 38), 500, 31, (0, 140, w, h))
    # 树
    rnd = random.Random(7)
    for i in range(9):
        x = 8 + i * 36 + rnd.randrange(-6, 6)
        th = rnd.randrange(60, 110)
        tw = rnd.randrange(6, 10)
        d.rectangle([x, h - th, x + tw, h], fill=(38, 30, 24))
        for k in range(4):
            r = rnd.randrange(12, 20)
            cy = h - th + rnd.randrange(-8, 12) - k * 6
            d.ellipse([x + tw // 2 - r, cy - r, x + tw // 2 + r, cy + r],
                      fill=[P["green_d"], P["green"], P["green_l"]][k % 3])
    # 小路
    d.polygon([(140, h), (170, h), (166, 120), (150, 120)], fill=(72, 62, 44))
    d.polygon([(146, 120), (162, 120), (160, 96), (152, 96)], fill=(80, 70, 50))
    return img


def bg_maze(w=320, h=180):
    img, d = new(w, h, P["stone_d"])
    # 墙
    d.rectangle([0, 0, w, 110], fill=P["stone"])
    for y in range(0, 110, 14):
        off = 0 if (y // 14) % 2 == 0 else 16
        for x in range(-16, w, 32):
            d.rectangle([x + off, y, x + off + 30, y + 12], outline=P["stone_d"])
    speckle(d, w, h, P["stone_l"], 700, 41, (0, 0, w, 110))
    speckle(d, w, h, P["stone_d"], 700, 42, (0, 0, w, 110))
    # 地面
    d.rectangle([0, 110, w, h], fill=(40, 42, 48))
    for y in range(110, h, 10):
        d.line([(0, y), (w, y)], fill=(34, 36, 42))
    # 拱门
    d.ellipse([120, 20, 200, 120], fill=P["stone_d"])
    d.ellipse([124, 24, 196, 120], fill=P["night"])
    # 火把
    for tx in (60, 260):
        d.rectangle([tx, 62, tx + 6, 88], fill=P["wood_d"])
        d.rectangle([tx - 3, 54, tx + 9, 64], fill=P["fire"])
        d.rectangle([tx, 56, tx + 6, 62], fill=P["fire_l"])
        for r in range(18, 4, -4):
            d.ellipse([tx + 3 - r, 58 - r, tx + 3 + r, 58 + r], outline=(84, 60, 44))
    return img


def bg_town(w=320, h=180):
    img, d = new(w, h, (96, 116, 140))
    dither_band(d, 0, 0, w, 90, (150, 176, 198), (110, 134, 160), step=3)
    # 远山
    d.polygon([(0, 92), (70, 58), (130, 92)], fill=(78, 96, 112))
    d.polygon([(90, 92), (170, 50), (250, 92)], fill=(66, 84, 100))
    d.polygon([(210, 92), (280, 62), (320, 92)], fill=(58, 74, 90))
    # 地面
    d.rectangle([0, 92, w, h], fill=(84, 78, 62))
    speckle(d, w, h, (96, 90, 72), 600, 51, (0, 92, w, h))
    # 房子
    rnd = random.Random(3)
    for i, (hx, hw, hh) in enumerate([(30, 54, 46), (110, 44, 38), (200, 60, 50), (270, 40, 34)]):
        top = 92 - hh
        d.rectangle([hx, top, hx + hw, 92], fill=P["wood_l"])
        d.polygon([(hx - 5, top), (hx + hw // 2, top - 18), (hx + hw + 5, top)], fill=P["red"])
        d.rectangle([hx + hw // 2 - 5, top + 8, hx + hw // 2 + 5, top + 20], fill=P["night"])
        d.point((hx + hw // 2, top + 12), fill=P["fire_l"])
        speckle(d, w, h, P["wood"], 200, 60 + i, (hx, top, hx + hw, 92))
    # 路
    d.polygon([(0, 150), (w, 138), (w, 168), (0, 176)], fill=(104, 96, 76))
    return img


# ---------------------------------------------------------------- 立绘

def portrait(kind="receptionist", expr="normal", w=64, h=96):
    img, d = new(w, h, (0, 0, 0))
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    skin, hair, cloth, trim = P["skin"], P["hair"], P["cloth"], P["gold"]

    if kind == "receptionist":
        hair, cloth, trim = P["hair"], P["cloth"], P["gold"]
    elif kind == "adventurer":
        hair, cloth, trim = (96, 68, 42), (78, 64, 48), (120, 90, 60)
    elif kind == "smith":
        hair, cloth, trim = (70, 50, 38), (110, 62, 42), (60, 60, 62)

    # 身体
    d.polygon([(10, 96), (14, 62), (24, 56), (40, 56), (50, 62), (54, 96)], fill=cloth)
    d.polygon([(24, 56), (32, 74), (40, 56)], fill=trim)
    d.rectangle([30, 62, 34, 96], fill=cloth)
    # 脖子
    d.rectangle([28, 48, 36, 60], fill=P["skin_s"])
    # 头
    d.ellipse([18, 12, 46, 52], fill=skin)
    d.rectangle([26, 44, 38, 52], fill=skin)
    # 头发
    if kind == "receptionist":
        d.ellipse([16, 8, 48, 40], fill=hair)
        d.rectangle([16, 24, 20, 52], fill=hair)
        d.rectangle([44, 24, 48, 52], fill=hair)
        d.ellipse([22, 14, 42, 32], fill=hair)
        d.ellipse([24, 12, 40, 26], fill=P["hair_l"])
    else:
        d.ellipse([17, 8, 47, 34], fill=hair)
        d.rectangle([17, 16, 21, 34], fill=hair)
        d.rectangle([43, 16, 47, 34], fill=hair)
    # 眼睛
    ex = [(26, 34), (36, 34)]
    for (x, y) in ex:
        if expr == "smile":
            d.line([(x - 2, y), (x + 2, y - 2)], fill=P["ink"])
            d.line([(x + 2, y - 2), (x + 5, y)], fill=P["ink"])
        elif expr == "surprise":
            d.ellipse([x - 2, y - 3, x + 3, y + 3], fill=P["white"])
            d.ellipse([x, y - 1, x + 2, y + 2], fill=P["ink"])
        else:
            d.rectangle([x - 1, y - 2, x + 3, y + 2], fill=P["ink"])
            d.point((x, y - 1), fill=P["white"])
    # 嘴
    if expr == "smile":
        d.line([(30, 44), (34, 44)], fill=(150, 80, 72))
    elif expr == "surprise":
        d.ellipse([30, 43, 34, 47], fill=(120, 60, 56))
    else:
        d.line([(30, 44), (34, 44)], fill=(150, 90, 82))
    # 腮红
    d.point((24, 42), fill=(224, 152, 138))
    d.point((40, 42), fill=(224, 152, 138))
    # 轮廓
    return img


# ---------------------------------------------------------------- 地图

def map_world(w=320, h=180):
    img, d = new(w, h, (28, 34, 30))
    # 草原底
    d.rectangle([0, 0, w, h], fill=(44, 58, 44))
    speckle(d, w, h, (52, 68, 50), 1400, 71)
    speckle(d, w, h, (36, 48, 38), 900, 72)
    # 河
    d.line([(0, 130), (60, 120), (120, 132), (190, 118), (260, 126), (320, 112)], fill=P["water"], width=5)
    d.line([(0, 131), (60, 121), (120, 133), (190, 119), (260, 127), (320, 113)], fill=P["water_l"], width=1)
    # 森林块
    rnd = random.Random(9)
    for i in range(40):
        x = 20 + rnd.randrange(0, 110)
        y = 30 + rnd.randrange(0, 70)
        d.ellipse([x - 3, y - 4, x + 3, y + 2], fill=P["green"])
        d.point((x, y - 4), fill=P["green_l"])
    # 山
    for i, (mx, my) in enumerate([(200, 40), (232, 34), (262, 44), (286, 36)]):
        d.polygon([(mx - 14, my + 12), (mx, my - 10), (mx + 14, my + 12)], fill=P["stone"])
        d.polygon([(mx - 5, my - 2), (mx, my - 10), (mx + 5, my - 2)], fill=P["white"])
    # 镇子
    d.rectangle([96, 84, 132, 104], fill=(120, 104, 78))
    d.polygon([(94, 84), (114, 70), (134, 84)], fill=P["red"])
    for i in range(6):
        d.rectangle([98 + i * 6, 104, 102 + i * 6, 112], fill=(96, 80, 58))
    # 路
    d.line([(114, 104), (114, 124)], fill=(150, 132, 96), width=2)
    d.line([(134, 94), (196, 74)], fill=(150, 132, 96), width=2)
    d.line([(96, 94), (40, 110)], fill=(150, 132, 96), width=2)
    # 迷宫入口（洞）
    d.ellipse([244, 96, 276, 120], fill=P["stone_d"])
    d.ellipse([250, 100, 270, 116], fill=P["night"])
    # 荒原
    d.rectangle([0, 0, w, 22], fill=(60, 52, 46))
    speckle(d, w, 22, (72, 62, 54), 200, 81)
    return img


# ---------------------------------------------------------------- 面板 / 图标

def panel_frame(size=48, edge=6):
    img, d = new(size, size, (0, 0, 0))
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, size - 1, size - 1], fill=(28, 33, 48, 235))
    d.rectangle([0, 0, size - 1, size - 1], outline=(200, 164, 92, 255), width=1)
    d.rectangle([2, 2, size - 3, size - 3], outline=(60, 68, 92, 255), width=1)
    for (x, y) in [(1, 1), (size - 3, 1), (1, size - 3), (size - 3, size - 3)]:
        d.point((x, y), fill=(232, 200, 120, 255))
    return img


def icon_quest(size=16):
    img, d = new(size, size, (0, 0, 0))
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([2, 2, size - 3, size - 3], fill=(222, 208, 176, 255))
    for i in range(4):
        d.line([(4, 5 + i * 3), (size - 5, 5 + i * 3)], fill=(120, 108, 88, 255))
    return img


def icon_coin(size=16):
    img, d = new(size, size, (0, 0, 0))
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([2, 2, size - 3, size - 3], fill=(200, 160, 84, 255), outline=(140, 104, 44, 255))
    d.ellipse([5, 5, size - 6, size - 6], outline=(232, 200, 120, 255))
    return img


def main():
    save(bg_guild(), "bg/guild_hall.png", scale=1)
    save(bg_forest(), "bg/forest.png", scale=1)
    save(bg_maze(), "bg/maze.png", scale=1)
    save(bg_town(), "bg/town.png", scale=1)
    save(map_world(), "bg/world_map.png", scale=4)
    for kind in ("receptionist", "adventurer", "smith"):
        for expr in ("normal", "smile", "surprise"):
            save(portrait(kind, expr), "portraits/%s_%s.png" % (kind, expr), scale=4)
    save(panel_frame(), "ui/panel.png", scale=2)
    save(icon_quest(), "ui/icon_quest.png", scale=3)
    save(icon_coin(), "ui/icon_coin.png", scale=3)


if __name__ == "__main__":
    main()
