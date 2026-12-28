# -*- coding: utf-8 -*-
"""灰桥镇镇图 v4 —— 手绘墨线 + 水彩淡彩的羊皮纸地图。

产物：art/town_gray_bridge.png（1600×1100）

和 v3 的区别（v3 被用户评为「丑」）：
  - 所有线条带抖动、双描（手绘墨线感），不再是几何直线
  - 建筑有落影、屋脊线、院落；桥画成三孔石拱桥
  - 树木是一簇簇圆斑 + 内部排线，不是小方点
  - 农田是带田垄的长条地块，不是棋盘格
  - 纸面：噪点、污渍、折痕、暗角
  - 标题用楷体放进图上角的题签框，地名用宋体楷体混排
  - 装饰边框 + 八角罗盘

布局仍依 data/world.json 的 12 个地点：
  北：林边、旧哨塔、深层入口（东北崖壁）
  中：小教堂、铁匠铺、灰桥公会、集市
  东：主街 → 渡鸦旅店 → 东门 → 灰桥 → 荒原边缘
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1600, 1100
SS = 2
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   "art", "town_gray_bridge.png")

# 纸与墨
PAPER   = (233, 222, 196)
PAPER_D = (214, 200, 172)
INK     = (58, 44, 32)
INK_SOFT= (92, 74, 56)
WASH_B  = (150, 176, 188)   # 水
WASH_G  = (168, 186, 148)   # 草木
WASH_F  = (200, 190, 150)   # 田
WASH_R  = (186, 164, 132)   # 建筑
WASH_RD = (150, 122, 92)    # 路
ACCENT  = (150, 66, 52)     # 朱砂（门、重点）
GOLD    = (146, 104, 56)

FONT_DIR = r"C:\Windows\Fonts"


def F(name, size):
    for cand in (name, "simkai.ttf", "simsun.ttc"):
        p = os.path.join(FONT_DIR, cand)
        if os.path.exists(p):
            try:
                return ImageFont.truetype(p, int(size * SS))
            except Exception:
                continue
    return ImageFont.load_default()


def S(v):
    return int(round(v * SS))


def jit(rnd, amt=1.4):
    return rnd.uniform(-amt, amt)


def ink_line(d, pts, width=2.0, color=INK, jitter=True, rnd=None, passes=2):
    """手绘墨线：抖动 + 双描。"""
    rnd = rnd or random
    for _ in range(passes):
        q = []
        for (x, y) in pts:
            if jitter:
                q.append((S(x + jit(rnd, 1.2)), S(y + jit(rnd, 1.2))))
            else:
                q.append((S(x), S(y)))
        if len(q) > 1:
            d.line(q, fill=color, width=max(1, S(width * (1.0 if _ == 0 else 0.7))),
                   joint="curve")
        for (x, y) in q:
            r = max(1, S(width * 0.5))
            d.ellipse([x - r, y - r, x + r, y + r], fill=color)


def wash_poly(d, pts, color):
    d.polygon([(S(x), S(y)) for x, y in pts], fill=color)


def poly(pts, dx=0.0, dy=0.0, rot=0.0, cx=0.0, cy=0.0):
    out = []
    for (x, y) in pts:
        px, py = x + dx - cx, y + dy - cy
        rx = px * math.cos(rot) - py * math.sin(rot) + cx
        ry = px * math.sin(rot) + py * math.cos(rot) + cy
        out.append((rx, ry))
    return out


def rect_pts(x, y, w, h, rot=0.0):
    base = [(x - w / 2, y - h / 2), (x + w / 2, y - h / 2),
            (x + w / 2, y + h / 2), (x - w / 2, y + h / 2)]
    return poly(base, rot=rot, cx=x, cy=y)


def building(d, rnd, x, y, w, h, rot=0.0, wash=WASH_R, shadow=(3.2, 3.6)):
    pts = rect_pts(x, y, w, h, rot)
    shadow_pts = poly(pts, dx=shadow[0], dy=shadow[1])
    wash_poly(d, shadow_pts, PAPER_D)
    wash_poly(d, pts, wash)
    ink_line(d, pts + [pts[0]], 1.5, INK, True, rnd, passes=1)
    # 屋脊
    if w >= 12 and h >= 9:
        ridge = [(x - w / 2 * 0.6, y), (x + w / 2 * 0.6, y)]
        ink_line(d, poly(ridge, rot=rot, cx=x, cy=y), 0.9, INK_SOFT, True, rnd, passes=1)


def tree(d, rnd, x, y, r, dark=False):
    col = (140, 162, 122) if not dark else (120, 144, 108)
    for i in range(3):
        rr = r * rnd.uniform(0.62, 1.0)
        cx = x + rnd.uniform(-r * 0.4, r * 0.4)
        cy = y + rnd.uniform(-r * 0.4, r * 0.4)
        d.ellipse([S(cx - rr), S(cy - rr), S(cx + rr), S(cy + rr)], fill=col)
    d.ellipse([S(x - r), S(y - r), S(x + r), S(y + r)], outline=(112, 132, 96), width=max(1, S(1)))
    # 内部排线
    for i in range(3):
        ax = x - r * 0.6 + i * r * 0.45
        ink_line(d, [(ax, y - r * 0.3), (ax + r * 0.5, y + r * 0.35)], 0.7,
                 (108, 128, 92), True, rnd, passes=1)


def river_curve(n=60):
    pts = []
    for i in range(n + 1):
        t = i / n
        y = 34 + t * (H - 68)
        x = 900 + 46 * math.sin(t * 4.0 + 0.4) + 16 * math.sin(t * 8.6 + 1.7)
        pts.append((x, y))
    return pts


RIVER_PTS = river_curve()


def river_at_y(y):
    best = min(RIVER_PTS, key=lambda p: abs(p[1] - y))
    return best[0]


def perp_at(i):
    a = RIVER_PTS[max(0, i - 1)]
    b = RIVER_PTS[min(len(RIVER_PTS) - 1, i + 1)]
    vx, vy = -(b[1] - a[1]), b[0] - a[0]
    n0 = math.hypot(vx, vy) or 1
    return vx / n0, vy / n0


def offset_band(half):
    left, right = [], []
    for i, (x, y) in enumerate(RIVER_PTS):
        nx, ny = perp_at(i)
        left.append((x + nx * half, y + ny * half))
        right.append((x - nx * half, y - ny * half))
    return left, right


def draw_river(d, rnd):
    lw, rw = offset_band(34)
    wash_poly(d, lw + rw[::-1], WASH_B)
    for band in (lw, rw):
        ink_line(d, band, 1.6, (104, 132, 144), True, rnd, passes=1)
    # 水流线
    for i in range(4, len(RIVER_PTS) - 4, 2):
        x, y = RIVER_PTS[i]
        nx, ny = perp_at(i)
        for k in (-12, 0, 12):
            x0, y0 = x + nx * k, y + ny * k
            ink_line(d, [(x0, y0), (x0 + nx * 3 - ny * 5, y0 + ny * 3 + nx * 5)],
                     0.7, (120, 148, 160), True, rnd, passes=1)


def draw_field(d, rnd, x, y, w, h, angle):
    """一垄田：带田垄线的长条。"""
    pts = rect_pts(x, y, w, h, angle)
    wash_poly(d, pts, WASH_F if rnd.random() < 0.6 else (188, 182, 142))
    ink_line(d, pts + [pts[0]], 1.0, (140, 128, 96), True, rnd, passes=1)
    n = max(2, int(w / 9))
    for i in range(1, n):
        t = i / n
        p0 = (x - w / 2 + w * t, y - h / 2)
        p1 = (x - w / 2 + w * t, y + h / 2)
        a = poly([p0], rot=angle, cx=x, cy=y)[0]
        b = poly([p1], rot=angle, cx=x, cy=y)[0]
        ink_line(d, [a, b], 0.6, (150, 138, 104), True, rnd, passes=1)


def draw_bridge(d, rnd, cx, cy):
    """三孔石拱桥。"""
    half = 52
    y0, y1 = cy - 13, cy + 13
    # 桥体
    deck = [(cx - half, y0), (cx + half, y0), (cx + half, y1), (cx - half, y1)]
    wash_poly(d, deck, (176, 156, 126))
    ink_line(d, deck + [deck[0]], 1.6, INK, True, rnd, passes=1)
    # 三孔
    for k in (-26, 0, 26):
        d.arc([S(cx + k - 11), S(cy - 4), S(cx + k + 11), S(cy + 16)],
              0, 180, fill=INK, width=max(1, S(1.4)))
    # 栏板
    for yy in (y0, y1):
        ink_line(d, [(cx - half, yy), (cx + half, yy)], 1.3, INK_SOFT, True, rnd, passes=1)
    for i in range(9):
        x = cx - half + half * 2 * i / 8
        ink_line(d, [(x, y0), (x, y1)], 0.6, (120, 98, 72), True, rnd, passes=1)


def draw_road(d, rnd, pts, width=6.0):
    """土路：两侧墨线 + 中间淡彩 + 车辙虚点。"""
    left, right = [], []
    for i, (x, y) in enumerate(pts):
        a = pts[max(0, i - 1)]
        b = pts[min(len(pts) - 1, i + 1)]
        vx, vy = b[0] - a[0], b[1] - a[1]
        n0 = math.hypot(vx, vy) or 1
        nx, ny = -vy / n0, vx / n0
        left.append((x + nx * width, y + ny * width))
        right.append((x - nx * width, y - ny * width))
    wash_poly(d, left + right[::-1], (214, 200, 168))
    ink_line(d, left, 1.2, (148, 126, 94), True, rnd, passes=1)
    ink_line(d, right, 1.2, (148, 126, 94), True, rnd, passes=1)
    for i in range(2, len(pts) * 2, 3):
        t = i / (len(pts) * 2 - 1)
        idx = min(len(pts) - 1, int(t * (len(pts) - 1)))
        x, y = pts[idx]
        d.point((S(x), S(y)), fill=(170, 150, 118))


def label(d, text, x, y, size=22, color=INK, font_name="simsun.ttc", anchor="mm", tilt=0.0):
    f = F(font_name, size)
    img = Image.new("RGBA", (S(text.__len__() * size * 1.6 + 40), S(size * 2.4)), (0, 0, 0, 0))
    dd = ImageDraw.Draw(img)
    dd.text((S(size), S(size * 0.8)), text, font=f, fill=color + (255,), anchor="lm")
    if abs(tilt) > 0.001:
        img = img.rotate(tilt, expand=True, resample=Image.BICUBIC)
    target = img.crop(img.getbbox()) if img.getbbox() else img
    px, py = S(x) - target.width // 2, S(y) - target.height // 2
    # 纸色描边（提亮背后）
    halo = target.filter(ImageFilter.MaxFilter(5))
    base = d._image if hasattr(d, "_image") else None
    return target, (px, py)


def paste_label(img, text, x, y, size=22, color=INK, font_name="simsun.ttc", tilt=0.0):
    f = F(font_name, size)
    tmp = Image.new("RGBA", (int(size * SS * len(text) * 2 + 80), int(size * SS * 3)),
                    (0, 0, 0, 0))
    td = ImageDraw.Draw(tmp)
    td.text((S(size * 0.6), S(size * 1.2)), text, font=f, fill=color + (255,), anchor="lm")
    bb = tmp.getbbox()
    if not bb:
        return
    tmp = tmp.crop(bb)
    if abs(tilt) > 0.001:
        tmp = tmp.rotate(tilt, expand=True, resample=Image.BICUBIC)
    # 纸色光晕
    halo = tmp.filter(ImageFilter.MaxFilter(7))
    halo_px = Image.new("RGBA", halo.size, PAPER + (0,))
    halo_px.putalpha(halo.getchannel("A").point(lambda v: min(235, v)))
    img.paste(halo_px, (S(x) - halo.width // 2, S(y) - halo.height // 2), halo_px)
    img.paste(tmp, (S(x) - tmp.width // 2, S(y) - tmp.height // 2), tmp)


def compass(d, rnd, cx, cy, r=46):
    d.ellipse([S(cx - r), S(cy - r), S(cx + r), S(cy + r)], outline=INK, width=max(1, S(1.6)))
    d.ellipse([S(cx - r + 6), S(cy - r + 6), S(cx + r - 6), S(cy + r - 6)],
              outline=INK_SOFT, width=max(1, S(1)))
    for i in range(8):
        a = math.tau * i / 8 - math.pi / 2
        ln = r - 4 if i % 2 == 0 else r * 0.55
        x2, y2 = cx + math.cos(a) * ln, cy + math.sin(a) * ln
        ink_line(d, [(cx, cy), (x2, y2)], 1.0, INK_SOFT, True, rnd, passes=1)
    # 北针
    tip = (cx, cy - r + 2)
    left = (cx - 7, cy + 8)
    right = (cx + 7, cy + 8)
    wash_poly(d, [tip, left, right], ACCENT)
    ink_line(d, [tip, left, right, tip], 1.0, INK, True, rnd, passes=1)


def border(d, rnd):
    d.rectangle([S(18), S(18), S(W - 18), S(H - 18)], outline=INK, width=max(2, S(1.8)))
    d.rectangle([S(26), S(26), S(W - 26), S(H - 26)], outline=INK_SOFT, width=max(1, S(0.8)))
    # 角花
    for (cx, cy, sx, sy) in ((40, 40, 1, 1), (W - 40, 40, -1, 1),
                             (40, H - 40, 1, -1), (W - 40, H - 40, -1, -1)):
        pts = [(cx, cy), (cx + sx * 34, cy), (cx, cy + sy * 34)]
        ink_line(d, pts, 1.2, INK_SOFT, True, rnd, passes=1)
        d.arc([S(cx + sx * 6 - 12), S(cy + sy * 6 - 12),
               S(cx + sx * 6 + 12), S(cy + sy * 6 + 12)], 0, 360,
              fill=INK_SOFT, width=max(1, S(1)))


def cartouche(img, rnd, x, y, w, h):
    d = ImageDraw.Draw(img)
    pts = rect_pts(x + w / 2, y + h / 2, w, h)
    wash_poly(d, pts, (238, 229, 205))
    ink_line(d, pts + [pts[0]], 1.8, INK, True, rnd, passes=2)
    d.rectangle([S(x + 6), S(y + 6), S(x + w - 6), S(y + h - 6)],
                outline=INK_SOFT, width=max(1, S(0.8)))


def paper_texture(img, rnd):
    """噪点 + 污渍 + 折痕 + 暗角。"""
    w, h = img.size
    noise = Image.new("L", (w // 2, h // 2))
    px = noise.load()
    for j in range(h // 2):
        for i in range(w // 2):
            px[i, j] = 128 + rnd.randint(-8, 8)
    noise = noise.resize((w, h), Image.BILINEAR)
    rgb = img.convert("RGB")
    tinted = Image.blend(rgb, Image.merge("RGB", (noise, noise, noise)), 0.06).convert("RGBA")
    tinted.putalpha(img.getchannel("A"))
    img.paste(tinted.convert("RGB"), (0, 0), img.getchannel("A"))

    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    # 污渍
    for _ in range(26):
        cx, cy = rnd.uniform(0, W), rnd.uniform(0, H)
        r = rnd.uniform(14, 58)
        od.ellipse([S(cx - r), S(cy - r), S(cx + r), S(cy + r)],
                   fill=(150, 128, 92, rnd.randint(3, 7)))
    # 折痕
    od.line([(S(W / 2), 0), (S(W / 2 + rnd.uniform(-3, 3)), S(H))],
            fill=(120, 102, 72, 26), width=max(1, S(2)))
    od.line([(0, S(H / 2)), (S(W), S(H / 2 + rnd.uniform(-3, 3)))],
            fill=(120, 102, 72, 22), width=max(1, S(2)))
    ov = ov.filter(ImageFilter.GaussianBlur(S(6)))
    img.alpha_composite(ov)

    # 暗角
    vig = Image.new("L", (w, h), 0)
    vd = ImageDraw.Draw(vig)
    vd.ellipse([-S(W * 0.18), -S(H * 0.22), S(W * 1.18), S(H * 1.22)], fill=255)
    vig = vig.filter(ImageFilter.GaussianBlur(S(70)))
    dark = Image.new("RGBA", (w, h), (118, 98, 66, 255))
    dark.putalpha(vig.point(lambda v: int((255 - v) * 0.30)))
    img.alpha_composite(dark)


def main():
    rnd = random.Random(20261120)
    img = Image.new("RGBA", (S(W), S(H)), PAPER + (255,))
    d = ImageDraw.Draw(img)

    # ---------------- 地貌底色 ----------------
    # 城外荒野淡淡一层
    wash_poly(d, [(70, 250), (740, 230), (770, 700), (700, 780), (120, 760), (70, 420)],
              (226, 216, 188))
    # 农田带（西南，斜垄）
    for row in range(4):
        for col in range(5):
            x = 120 + col * 62 + row * 10
            y = 566 + row * 34
            draw_field(d, rnd, x, y, 56, 26, -0.06 + rnd.uniform(-0.02, 0.02))
    # 北面林带
    wash_poly(d, [(60, 60), (700, 44), (726, 150), (620, 172), (300, 186), (70, 166)],
              (204, 214, 178))
    # 森林边缘的树
    for _ in range(46):
        x = rnd.uniform(70, 700)
        y = rnd.uniform(56, 160)
        if (x - 700) ** 2 + (y - 150) ** 2 > 3000:
            tree(d, rnd, x, y, rnd.uniform(6, 11))
    # 零散树
    for (x, y, r) in ((150, 300, 9), (120, 400, 7), (620, 690, 10), (200, 240, 8)):
        tree(d, rnd, x, y, r)

    # ---------------- 河 ----------------
    draw_river(d, rnd)

    # ---------------- 路 ----------------
    main_road = [(70, 476), (200, 470), (330, 468), (450, 470), (560, 474),
                 (660, 478), (740, 482), (800, 486)]
    draw_road(d, rnd, main_road, 7.5)
    draw_road(d, rnd, [(800, 486), (900, 492), (1010, 494), (1150, 496)], 6.5)
    draw_road(d, rnd, [(512, 300), (516, 380), (512, 468)], 5)
    draw_road(d, rnd, [(512, 478), (520, 560), (548, 640), (590, 690)], 5)
    draw_road(d, rnd, [(330, 468), (330, 400), (366, 340), (392, 300)], 4.2)
    draw_road(d, rnd, [(470, 500), (420, 530), (380, 552)], 4.2)
    draw_road(d, rnd, [(640, 480), (660, 420), (700, 372)], 3.6)

    # ---------------- 建筑 ----------------
    # 主街两侧
    for (x0, y0, x1, y1, n, side) in (
            (200, 470, 330, 468, 6, -1), (200, 470, 330, 468, 5, 1),
            (330, 468, 450, 470, 5, -1), (330, 468, 450, 470, 5, 1),
            (560, 474, 660, 478, 4, -1), (560, 474, 660, 478, 4, 1),
            (660, 478, 760, 482, 3, -1), (660, 478, 760, 482, 3, 1)):
        for i in range(n):
            t = (i + 0.5) / n
            bx = x0 + (x1 - x0) * t + rnd.uniform(-4, 4)
            by = y0 + (y1 - y0) * t + side * rnd.uniform(24, 44)
            building(d, rnd, bx, by, rnd.uniform(26, 38), rnd.uniform(20, 28),
                     rnd.uniform(-0.18, 0.18))
    # 南北街
    for side in (-1, 1):
        for i in range(5):
            y = 320 + i * 34
            building(d, rnd, 512 + side * rnd.uniform(24, 40), y,
                     rnd.uniform(18, 26), rnd.uniform(15, 20), rnd.uniform(-0.2, 0.2))
    # 南街
    for side in (-1, 1):
        for i in range(4):
            building(d, rnd, 522 + side * rnd.uniform(22, 36), 560 + i * 34,
                     rnd.uniform(18, 26), rnd.uniform(15, 20), rnd.uniform(-0.2, 0.2))
    # 城外东岸零散
    for _ in range(5):
        building(d, rnd, rnd.uniform(1030, 1160), rnd.uniform(300, 420),
                 rnd.uniform(18, 26), rnd.uniform(15, 20), rnd.uniform(-0.2, 0.2))

    # 集市广场
    cx, cy = 500, 462
    d.ellipse([S(cx - 44), S(cy - 38), S(cx + 44), S(cy + 38)],
              fill=(226, 214, 184), outline=INK_SOFT, width=max(1, S(1.2)))
    for (px, py) in ((cx - 26, cy - 18), (cx + 2, cy - 18), (cx + 28, cy - 18),
                     (cx - 26, cy + 16), (cx + 2, cy + 16), (cx + 28, cy + 16)):
        building(d, rnd, px, py, 16, 11, rnd.uniform(-0.1, 0.1), wash=(206, 186, 152))
    # 水池
    d.ellipse([S(cx - 6), S(cy - 6), S(cx + 6), S(cy + 6)], fill=WASH_B,
              outline=INK_SOFT, width=max(1, S(1)))

    # 公会：带院子的两层石屋
    gx, gy = 540, 545
    gpts = rect_pts(gx, gy, 50, 36)
    wash_poly(d, poly(gpts, dx=4, dy=4), PAPER_D)
    wash_poly(d, gpts, (196, 176, 146))
    ink_line(d, gpts + [gpts[0]], 2.0, INK, True, rnd, passes=2)
    building(d, rnd, gx, gy, 40, 26, 0)
    ink_line(d, [(gx - 10, gy - 13), (gx - 10, gy + 13)], 1.0, INK_SOFT, True, rnd, passes=1)
    # 旗杆
    ink_line(d, [(gx - 22, gy - 12), (gx - 22, gy - 36)], 1.3, INK, True, rnd, passes=1)
    wash_poly(d, [(gx - 22, gy - 36), (gx - 4, gy - 32), (gx - 22, gy - 28)], ACCENT)

    # 旅店
    ix, iy = 690, 424
    building(d, rnd, ix, iy, 36, 24, 0, wash=(198, 178, 148))
    ink_line(d, [(ix - 18, iy + 12), (ix + 18, iy + 12)], 1.0, INK_SOFT, True, rnd, passes=1)

    # 铁匠铺：石块大屋 + 烟囱 + 煤堆
    sx, sy = 384, 590
    building(d, rnd, sx, sy, 34, 26, 0.08, wash=(184, 164, 138))
    d.rectangle([S(sx + 8), S(sy - 20), S(sx + 15), S(sy - 8)], fill=(150, 132, 108),
                outline=INK_SOFT, width=max(1, S(0.8)))
    for i in range(3):
        d.arc([S(sx + 6 - i * 2), S(sy - 34 - i * 9), S(sx + 20 + i * 3), S(sy - 20 - i * 9)],
              200, 340, fill=(132, 122, 106), width=max(1, S(1.2)))
    for i in range(4):
        d.ellipse([S(sx - 16 + i * 4), S(sy + 18 + i), S(sx - 8 + i * 4), S(sy + 26 + i)],
                  fill=(96, 88, 78))

    # 教堂
    chx, chy = 392, 292
    building(d, rnd, chx, chy, 30, 22, 0, wash=(202, 192, 166))
    d.rectangle([S(chx - 4), S(chy - 26), S(chx + 4), S(chy - 12)], fill=(198, 186, 160),
                outline=INK, width=max(1, S(1)))
    ink_line(d, [(chx, chy - 36), (chx, chy - 26)], 1.2, INK, True, rnd, passes=1)
    ink_line(d, [(chx - 4, chy - 32), (chx + 4, chy - 32)], 1.2, INK, True, rnd, passes=1)

    # 东门 + 灰桥
    bx = river_at_y(492)
    draw_bridge(d, rnd, bx, 492)
    gx2 = 790
    wash_poly(d, [(gx2 - 6, 462), (gx2 + 6, 462), (gx2 + 6, 520), (gx2 - 6, 520)],
              (176, 156, 126))
    ink_line(d, [(gx2 - 6, 462), (gx2 + 6, 462), (gx2 + 6, 520), (gx2 - 6, 520),
                 (gx2 - 6, 462)], 1.6, INK, True, rnd, passes=2)

    # 旧哨塔（西北林缘，半塌）
    tx, ty = 214, 246
    d.rectangle([S(tx - 9), S(ty - 12), S(tx + 9), S(ty + 12)], fill=(190, 176, 150),
                outline=INK, width=max(1, S(1.4)))
    ink_line(d, [(tx - 10, ty - 12), (tx - 4, ty - 18), (tx + 4, ty - 11), (tx + 10, ty - 16)],
             1.4, INK, True, rnd, passes=1)

    # 深层入口（东北崖壁）
    kx, ky = 780, 208
    # 崖体：上缘锯齿
    top = []
    for i in range(9):
        x0 = kx - 66 + i * 16
        top.append((x0, ky - 40 + (i % 2) * 9 + rnd.uniform(-2, 2)))
    face = [(kx - 66, ky + 10), (kx + 62, ky + 8)]
    wash_poly(d, top + [face[1], face[0]], (198, 188, 160))
    ink_line(d, top, 1.6, INK, True, rnd, passes=2)
    ink_line(d, [(kx - 66, ky + 10), (kx + 62, ky + 8)], 1.2, INK_SOFT, True, rnd, passes=1)
    for i in range(11):
        x0 = kx - 62 + i * 12
        ink_line(d, [(x0, ky - 24 + (i % 3) * 3), (x0 + 5, ky + 8)], 0.8,
                 (152, 138, 114), True, rnd, passes=1)
    d.arc([S(kx - 14), S(ky - 16), S(kx + 14), S(ky + 16)], 180, 360, fill=INK,
          width=max(2, S(2.4)))
    ink_line(d, [(kx - 14, ky), (kx - 14, ky + 12)], 1.6, INK, True, rnd, passes=1)
    ink_line(d, [(kx + 14, ky), (kx + 14, ky + 12)], 1.6, INK, True, rnd, passes=1)

    # 荒原边缘（东岸）
    wx, wy = 1120, 500
    for k in (-14, 0, 14):
        ink_line(d, [(wx + k, wy - 8), (wx + k + 9, wy + 8)], 1.2, (140, 112, 78), True, rnd, passes=1)
        ink_line(d, [(wx + k, wy - 8), (wx + k - 9, wy + 8)], 1.2, (140, 112, 78), True, rnd, passes=1)
    # 荒原：枯树（无叶，主干加分叉）
    for (dx, dy, h) in ((1040, 380, 26), (1130, 430, 22), (1080, 620, 24), (1160, 560, 20)):
        ink_line(d, [(dx, dy), (dx + 2, dy - h)], 1.4, (120, 98, 72), True, rnd, passes=1)
        for k in (-1, 1):
            ink_line(d, [(dx + 1, dy - h * 0.55), (dx + k * 9, dy - h * 0.85)], 1.0,
                     (120, 98, 72), True, rnd, passes=1)
    # 风蚀岩柱
    for (dx, dy, w0, h0) in ((1035, 560, 12, 20), (1148, 340, 10, 16), (1105, 660, 14, 22)):
        pts = [(dx - w0, dy), (dx - w0 * 0.6, dy - h0), (dx + w0 * 0.6, dy - h0), (dx + w0, dy)]
        wash_poly(d, pts, (192, 176, 148))
        ink_line(d, pts + [pts[0]], 1.2, (132, 110, 82), True, rnd, passes=1)
    # 荒原小径（从桥通向东南）
    for i in range(9):
        x0 = 960 + i * 20
        y0 = 500 + i * 14
        d.point((S(x0), S(y0)), fill=(150, 130, 96))
    for _ in range(46):
        d.point((S(rnd.uniform(1010, 1180)), S(rnd.uniform(300, 720))), fill=(150, 130, 96))

    # ---------------- 装饰 ----------------
    border(d, rnd)
    compass(d, rnd, 1096, 128, 42)
    cartouche(img, rnd, 60, 930, 300, 96)

    # ---------------- 纸纹 ----------------
    paper_texture(img, rnd)

    # ---------------- 文字（最后贴，保持清晰） ----------------
    d = ImageDraw.Draw(img)
    paste_label(img, "灰 桥 镇", 210, 962, 34, INK, "simkai.ttf")
    paste_label(img, "翠野平原 · 银穗城北 · 公会分会所在", 210, 998, 15, INK_SOFT, "simsun.ttc")
    paste_label(img, "林边", 300, 108, 24, (74, 92, 66), "simkai.ttf")
    paste_label(img, "旧哨塔", 214, 286, 17, INK_SOFT)
    paste_label(img, "小教堂", 392, 336, 18, INK)
    paste_label(img, "集市", 500, 398, 20, INK, "simkai.ttf")
    paste_label(img, "灰桥公会", 540, 612, 19, (60, 78, 100), "simkai.ttf")
    paste_label(img, "铁匠铺", 384, 644, 18, (110, 74, 46))
    paste_label(img, "渡鸦旅店", 690, 392, 18, INK)
    paste_label(img, "东门", 790, 546, 18, ACCENT)
    paste_label(img, "灰桥", int(bx), 546, 19, INK, "simkai.ttf")
    paste_label(img, "深层 · 第一层", 780, 250, 17, (96, 82, 118))
    paste_label(img, "荒原边缘", 1120, 546, 19, (128, 96, 62), "simkai.ttf")
    paste_label(img, "北", 1096, 60, 15, INK_SOFT, "simkai.ttf")
    # 比例尺
    ink_line(d, [(392, 1006), (552, 1006)], 1.2, INK_SOFT, True, rnd, passes=1)
    for x in (392, 472, 552):
        ink_line(d, [(x, 1000), (x, 1012)], 1.2, INK_SOFT, True, rnd, passes=1)
    paste_label(img, "0        150       300 步", 472, 1030, 13, INK_SOFT)

    out = img.convert("RGB").resize((W, H), Image.LANCZOS)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    out.save(OUT)
    print("已写出", OUT, out.size)


if __name__ == "__main__":
    main()
