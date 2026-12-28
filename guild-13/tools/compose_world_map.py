# -*- coding: utf-8 -*-
"""大陆地图：Cartographer 底图（seed=telas）＋ 泰拉瑟九区域、九城、五商路、灰桥镇。

用法：
    python compose_world_map.py            # 出正式图
    python compose_world_map.py --grid     # 出带坐标网格的调试图（先看这个定位置）

输出：art/world_map_telas.png（1600×1080 左右）
     --grid 时输出 shots/world_grid.png
"""
import io
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont



ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "shots", "world_telas_clean.png")
OUT = os.path.join(ROOT, "art", "world_map_telas.png")
GRID_OUT = os.path.join(ROOT, "shots", "world_grid.png")

# 从 2400×1600 截图里裁掉程序界面
CROP = (398, 182, 2350, 1438)

# 九区域：归一化坐标、名称、颜色
REGIONS = [
    ("霜脊山脉",   0.352, 0.146, (88, 74, 70)),
    ("星辉森林",   0.108, 0.180, (58, 92, 58)),
    ("石炉山脉",   0.712, 0.082, (104, 84, 60)),
    ("星落废墟",   0.522, 0.318, (112, 88, 124)),
    ("龙脊原",     0.268, 0.372, (126, 94, 60)),
    ("翠野平原",   0.318, 0.632, (92, 112, 66)),
    ("灰烬荒原",   0.772, 0.322, (138, 102, 64)),
    ("海潮海岸",   0.392, 0.760, (56, 98, 126)),
    ("齿轮湾",     0.636, 0.726, (138, 98, 52)),
]

# 九城：归一化坐标 + 名称
CITIES = [
    ("霜牙堡", 0.442, 0.212),
    ("伊瑟兰", 0.148, 0.258),
    ("石炉城", 0.642, 0.178),
    ("暗影城", 0.600, 0.222),
    ("龙眠城", 0.378, 0.442),
    ("银穗城", 0.442, 0.640),
    ("潮汐城", 0.500, 0.782),
    ("齿轮港", 0.678, 0.662),
    ("荒原集会", 0.662, 0.440),
]

# 灰桥镇（起点）
START = ("灰桥镇", 0.432, 0.682)

# 五条商路（用城名连）
ROUTES = [
    ("伊瑟兰", "银穗城"),
    ("石炉城", "银穗城"),
    ("潮汐城", "齿轮港"),
    ("霜牙堡", "石炉城"),
    ("银穗城", "荒原集会"),
]

FONT_DIR = r"C:\Windows\Fonts"


def F(name, size):
    for cand in (name, "simkai.ttf", "simsun.ttc"):
        p = os.path.join(FONT_DIR, cand)
        if os.path.exists(p):
            try:
                return ImageFont.truetype(p, size)
            except Exception:
                continue
    return ImageFont.load_default()


INK = (58, 44, 32)
INK_SOFT = (98, 80, 58)
PAPER = (238, 229, 203)


def ink(d, pts, width=2, color=INK_SOFT, dash=None):
    if dash:
        x0, y0 = pts[0]
        x1, y1 = pts[1]
        n = max(2, int(((x1 - x0) ** 2 + (y1 - y0) ** 2) ** 0.5 / (dash * 2)))
        for i in range(n):
            t0, t1 = i / n, (i + 0.55) / n
            d.line([(x0 + (x1 - x0) * t0, y0 + (y1 - y0) * t0),
                    (x0 + (x1 - x0) * t1, y0 + (y1 - y0) * t1)], fill=color, width=width)
        return
    d.line(pts, fill=color, width=width, joint="curve")


def text(img, s, x, y, size=20, color=INK, font="simkai.ttf"):
    f = F(font, size)
    tmp = Image.new("RGBA", (size * len(s) * 3 + 60, size * 4), (0, 0, 0, 0))
    td = ImageDraw.Draw(tmp)
    td.text((size, size * 1.4), s, font=f, fill=color + (255,), anchor="lm")
    bb = tmp.getbbox()
    if not bb:
        return
    tmp = tmp.crop(bb)
    halo = tmp.filter(ImageFilter.MaxFilter(9))
    paper = Image.new("RGBA", halo.size, PAPER + (0,))
    paper.putalpha(halo.getchannel("A").point(lambda v: min(242, v)))
    img.paste(paper, (x - halo.width // 2, y - halo.height // 2), paper)
    img.paste(tmp, (x - tmp.width // 2, y - tmp.height // 2), tmp)


def city_mark(d, x, y, color=INK):
    d.ellipse([x - 6, y - 6, x + 6, y + 6], fill=color, outline=(248, 240, 218), width=2)
    d.ellipse([x - 11, y - 11, x + 11, y + 11], outline=color, width=1)


def _setup_stdout():
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")


def main():
    grid = "--grid" in sys.argv
    src = Image.open(SRC).convert("RGB")
    box = src.crop(CROP)
    W = 1600
    H = int(W * box.height / box.width)
    img = box.resize((W, H), Image.LANCZOS).convert("RGBA")
    d = ImageDraw.Draw(img)

    if grid:
        step = 0.1
        for i in range(11):
            fx = i * step
            d.line([(int(W * fx), 0), (int(W * fx), H)], fill=(200, 60, 60, 120), width=1)
            d.line([(0, int(H * fx)), (W, int(H * fx))], fill=(200, 60, 60, 120), width=1)
            text(img, "%.1f" % fx, int(W * fx), 18, 14, (180, 40, 40), "simsun.ttc")
            text(img, "%.1f" % fx, 30, int(H * fx), 14, (180, 40, 40), "simsun.ttc")
        out = os.path.join(ROOT, "shots", "world_grid.png")
        img.convert("RGB").save(out)
        print("已写出调试网格", out, img.size)
        return

    # 商路
    cmap = {n: (nx, ny) for (n, nx, ny) in CITIES}
    for (a, b) in ROUTES:
        if a in cmap and b in cmap:
            ax, ay = int(cmap[a][0] * W), int(cmap[a][1] * H)
            bx, by = int(cmap[b][0] * W), int(cmap[b][1] * H)
            ink(d, [(ax, ay), (bx, by)], 2, (150, 118, 82), dash=7)

    # 区域名
    for (name, nx, ny, col) in REGIONS:
        text(img, name, int(nx * W), int(ny * H), 24, col)

    # 城市：只画点，名字由游戏里的按钮显示（避免和按钮文字重影）
    named = Image.new("RGBA", img.size, (0, 0, 0, 0))
    nd = ImageDraw.Draw(named)
    for (name, nx, ny) in CITIES:
        x, y = int(nx * W), int(ny * H)
        city_mark(d, x, y, INK)
        offs = {"银穗城": (44, -6)}
        dx, dy = offs.get(name, (0, 30))
        text(named, name, x + dx, y + dy, 18, INK)

    # 起点
    sx, sy = int(START[1] * W), int(START[2] * H)
    d.polygon([(sx, sy - 12), (sx + 9, sy), (sx, sy + 12), (sx - 9, sy)],
              fill=(160, 60, 48), outline=(248, 240, 218))
    text(named, START[0], sx + 42, sy + 6, 18, (150, 56, 44))

    # 盖掉底图自带比例尺（右下），换成我们的
    d.rectangle([int(W * 0.730), int(H * 0.916), int(W * 0.997), int(H * 0.952)], fill=(238, 229, 203))
    ink(d, [(int(W * 0.800), int(H * 0.934)), (int(W * 0.950), int(H * 0.934))], 2, INK_SOFT)
    for fx in (0.800, 0.875, 0.950):
        ink(d, [(int(W * fx), int(H * 0.926)), (int(W * fx), int(H * 0.942))], 2, INK_SOFT)
    text(img, "0        300        600 里", int(W * 0.875), int(H * 0.906), 14, INK_SOFT, "simsun.ttc")

    # 题签 + 图例位置
    d.rectangle([44, H - 132, 470, H - 44], fill=PAPER, outline=INK_SOFT, width=2)
    text(img, "泰 拉 瑟", 240, H - 104, 32, INK, "simkai.ttf")
    text(img, "Telasér · 星落灾变后三百年", 240, H - 68, 15, INK_SOFT, "simsun.ttc")

    out = os.path.join(ROOT, "art", "world_map_telas.png")
    img.convert("RGB").save(out)
    print("已写出", out, img.size)

    preview = Image.alpha_composite(img, named)
    pv = os.path.join(ROOT, "shots", "world_map_named.png")
    preview.convert("RGB").save(pv)
    print("已写出带名字预览", pv)


if __name__ == "__main__":
    _setup_stdout()
    main()
