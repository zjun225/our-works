# -*- coding: utf-8 -*-
"""灰桥镇镇图：Cartographer 底图（seed=graybridge，1200 人，无城墙）＋ 我们的十二个地点。

底图来源命令见 docs/镇图工作流.md。这张底图的地形和我们的设定对得上：
  河从东北进来、纵贯东侧 → 镇子在西岸 → 河上有桥 → 北面是果园林带 → 东岸是农田/野地（荒原方向）

调位置只改 PLACES（归一化 0~1）。
"""
import io
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont



ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "shots", "seed_graybridge.png")
OUT = os.path.join(ROOT, "art", "town_gray_bridge.png")

# 2000×1250 截图里地图框的范围（裁掉左边栏、顶部工具栏、底部状态条）
CROP = (352, 62, 1952, 1166)

# (名字, x, y, 图标, 颜色)
PLACES = [
    ("集市",           0.474, 0.452, "dot",    (150, 96, 48)),
    ("灰桥公会",       0.444, 0.545, "dot",    (58, 78, 104)),
    ("渡鸦旅店",       0.578, 0.412, "dot",    (110, 74, 52)),
    ("小教堂",         0.500, 0.330, "dot",    (72, 72, 84)),
    ("铁匠铺",         0.360, 0.605, "dot",    (128, 70, 44)),
    ("东门",           0.652, 0.398, "gate",   (140, 58, 46)),
    ("灰桥",           0.706, 0.402, "bridge", (58, 92, 118)),
    ("荒原边缘",       0.895, 0.560, "camp",   (150, 112, 62)),
    ("林边",           0.300, 0.110, "forest", (72, 96, 64)),
    ("旧哨塔",         0.148, 0.235, "tower",  (96, 88, 76)),
    ("深层 · 第一层",  0.800, 0.150, "arch",   (96, 80, 116)),
    ("深层 · 第二层",  0.860, 0.205, "arch2",  (96, 80, 116)),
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


def ink(d, pts, width=2, color=(96, 78, 54)):
    d.line(pts, fill=color, width=width, joint="curve")


def marker(d, kind, x, y, color):
    r = 7
    halo = (246, 238, 214)
    if kind == "dot":
        d.ellipse([x - r, y - r, x + r, y + r], fill=color, outline=halo, width=2)
    elif kind == "gate":
        d.rectangle([x - 8, y - 10, x + 8, y + 10], outline=color, width=3)
        d.line([(x - 8, y), (x + 8, y)], fill=color, width=2)
    elif kind == "bridge":
        d.rectangle([x - 13, y - 6, x + 13, y + 6], fill=color, outline=halo, width=2)
        for k in range(-2, 3):
            d.line([(x + k * 5, y - 6), (x + k * 5, y + 6)], fill=halo, width=1)
    elif kind == "tower":
        d.polygon([(x, y - 12), (x + 9, y + 8), (x - 9, y + 8)], fill=color, outline=halo)
    elif kind in ("arch", "arch2"):
        d.arc([x - 10, y - 10, x + 10, y + 10], 180, 360, fill=color, width=3)
        d.line([(x - 10, y), (x - 10, y + 8)], fill=color, width=3)
        d.line([(x + 10, y), (x + 10, y + 8)], fill=color, width=3)
    elif kind == "camp":
        for dx in (-9, 0, 9):
            d.polygon([(x + dx, y - 8), (x + dx + 6, y + 7), (x + dx - 6, y + 7)],
                      outline=color, width=2)
    elif kind == "forest":
        for dx, dy in ((-11, 2), (0, -5), (11, 3)):
            d.ellipse([x + dx - 7, y + dy - 7, x + dx + 7, y + dy + 7],
                      fill=color, outline=halo, width=1)


def text(img, s, x, y, size=21, color=(72, 56, 40), font="simkai.ttf"):
    f = F(font, size)
    tmp = Image.new("RGBA", (size * len(s) * 3 + 60, size * 4), (0, 0, 0, 0))
    td = ImageDraw.Draw(tmp)
    td.text((size, size * 1.4), s, font=f, fill=color + (255,), anchor="lm")
    bb = tmp.getbbox()
    if not bb:
        return
    tmp = tmp.crop(bb)
    halo = tmp.filter(ImageFilter.MaxFilter(9))
    paper = Image.new("RGBA", halo.size, (244, 236, 212, 0))
    paper.putalpha(halo.getchannel("A").point(lambda v: min(240, v)))
    img.paste(paper, (x - halo.width // 2, y - halo.height // 2), paper)
    img.paste(tmp, (x - tmp.width // 2, y - tmp.height // 2), tmp)


def _setup_stdout():
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")


def main():
    src = Image.open(SRC).convert("RGB")
    box = src.crop(CROP)
    W = 1600
    H = int(W * box.height / box.width)
    img = box.resize((W, H), Image.LANCZOS).convert("RGBA")
    d = ImageDraw.Draw(img)

    named = Image.new("RGBA", img.size, (0, 0, 0, 0))
    for (name, nx, ny, kind, col) in PLACES:
        x, y = int(nx * W), int(ny * H)
        marker(d, kind, x, y, col)
        text(named, name, x, y + 26, 20, col)   # 只进预览图，主图里由游戏按钮画地名

    # 盖掉底图自带比例尺（用周围纸色，别露出一块白），画我们自己的
    d.rectangle([int(W * 0.865), int(H * 0.897), W - 8, int(H * 0.952)], fill=(237, 228, 203))
    ink(d, [(int(W * 0.880), int(H * 0.918)), (int(W * 0.958), int(H * 0.918))], 2)
    for fx in (0.880, 0.919, 0.958):
        ink(d, [(int(W * fx), int(H * 0.912)), (int(W * fx), int(H * 0.924))], 2)
    text(img, "0        150       300 步", int(W * 0.919), int(H * 0.898), 14,
         (96, 78, 54), "simsun.ttc")

    # 题签
    d.rectangle([54, H - 126, 520, H - 44], fill=(239, 230, 205), outline=(96, 78, 54), width=2)
    text(img, "灰 桥 镇", 300, H - 98, 34, (72, 56, 40), "simkai.ttf")
    text(img, "翠野平原 · 银穗城北 · 公会分会所在", 292, H - 62, 15, (96, 78, 54), "simsun.ttc")

    out = img.convert("RGB")
    out.save(OUT)
    preview = Image.alpha_composite(img, named).convert("RGB")
    pv_path = os.path.join(ROOT, "shots", "town_named.png")
    preview.save(pv_path)
    print("已写出", OUT, out.size, "（预览带地名：", pv_path, "）")


if __name__ == "__main__":
    _setup_stdout()
    main()
