# -*- coding: utf-8 -*-
"""立绘 v3：Q 版 + 轮廓线 + 每个人有各自的识别特征。

受付娘：长发、领结、制服
冒险者：短发、护额带、皮甲肩
铁匠：光头、络腮胡、围裙
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "art")
SCALE = 3

INK = (30, 26, 32)
W, H = 80, 112

SKIN = (238, 202, 168)
SKIN_S = (204, 162, 130)
SKIN_L = (252, 226, 198)
WHITE = (248, 244, 236)
IRIS = (72, 94, 136)
IRIS_D = (44, 58, 92)
BLUSH = (236, 168, 156)
MOUTH = (152, 78, 72)

PAL = {
    "receptionist": {
        "hair": (132, 92, 56), "hair_l": (176, 130, 80), "hair_d": (92, 60, 38),
        "cloth": (58, 76, 112), "cloth_l": (86, 112, 156), "trim": (208, 172, 96),
    },
    "adventurer": {
        "hair": (86, 60, 40), "hair_l": (122, 88, 58), "hair_d": (58, 40, 26),
        "cloth": (92, 74, 52), "cloth_l": (124, 102, 74), "trim": (150, 112, 66),
    },
    "smith": {
        "hair": (62, 48, 42), "hair_l": (96, 76, 66), "hair_d": (40, 32, 28),
        "cloth": (116, 66, 46), "cloth_l": (150, 90, 64), "trim": (92, 88, 86),
    },
}

CX = 40


def _poly(d, pts, fill):
    d.polygon(pts, fill=INK)
    d.polygon(pts, fill=fill)


def draw_body(d, kind, pal):
    """身体：不同职业不同轮廓。"""
    if kind == "smith":
        body = [(10, H), (16, 78), (28, 70), (52, 70), (64, 78), (70, H)]
    elif kind == "adventurer":
        body = [(15, H), (19, 78), (29, 71), (51, 71), (61, 78), (65, H)]
    else:
        body = [(16, H), (20, 79), (29, 72), (51, 72), (60, 79), (64, H)]
    _poly(d, body, pal["cloth"])
    # 亮面/暗面
    d.polygon([(body[1][0], body[1][1]), (29, 71), (40, 76), (40, H), (body[0][0], H)], fill=pal["cloth_l"])
    d.polygon([(51, 71), (body[4][0], body[4][1]), (body[5][0], H), (40, H), (40, 76)], fill=pal["cloth"])

    if kind == "receptionist":
        # 白衬衫领 + 领结 + 金色徽章
        d.polygon([(29, 72), (40, 88), (51, 72)], fill=(242, 238, 230))
        d.polygon([(32, 72), (40, 84), (48, 72)], fill=(232, 226, 214))
        d.polygon([(35, 84), (45, 84), (45, 92), (35, 92)], fill=pal["trim"])
        d.point((40, 88), fill=(252, 240, 204))
        # 制服条纹
        d.line([(22, 92), (34, 92)], fill=pal["trim"])
        d.line([(46, 92), (58, 92)], fill=pal["trim"])
    elif kind == "adventurer":
        # 皮甲肩片 + 皮带扣
        d.polygon([(19, 78), (30, 73), (32, 84), (22, 90)], fill=pal["cloth_l"])
        d.polygon([(61, 78), (50, 73), (48, 84), (58, 90)], fill=pal["cloth_l"])
        d.polygon([(34, 88), (46, 88), (48, 100), (32, 100)], fill=(70, 56, 40))
        d.rectangle([37, 90, 43, 96], fill=pal["trim"])
        d.point((40, 93), fill=(250, 226, 150))
    else:
        # 围裙 + 领口
        d.polygon([(30, 72), (40, 86), (50, 72)], fill=(60, 54, 50))
        d.polygon([(30, 92), (50, 92), (54, H), (26, H)], fill=(74, 68, 62))
        d.line([(34, 96), (46, 96)], fill=(52, 48, 44))


def draw_head(d, kind, pal):
    rw, rh = 25, 26
    cy = 40
    d.ellipse([CX - rw - 1, cy - rh - 1, CX + rw + 1, cy + rh + 1], fill=INK)
    d.ellipse([CX - rw, cy - rh, CX + rw, cy + rh], fill=SKIN)
    # 下巴阴影
    d.arc([CX - rw + 3, cy - 2, CX + rw - 3, cy + rh - 2], 20, 160, fill=SKIN_S)
    # 高光
    d.ellipse([CX - rw + 5, cy - rh + 5, CX - 2, cy - 2], fill=SKIN_L)


def draw_hair(d, kind, pal):
    hair, hl, hd = pal["hair"], pal["hair_l"], pal["hair_d"]
    cy = 40
    if kind == "receptionist":
        # 长发：盖住两颊垂到肩
        d.ellipse([CX - 28, cy - 32, CX + 28, cy + 8], fill=INK)
        d.ellipse([CX - 27, cy - 31, CX + 27, cy + 7], fill=hair)
        d.polygon([(CX - 27, cy - 8), (CX - 18, cy - 10), (CX - 16, cy + 30), (CX - 26, cy + 28)], fill=hair)
        d.polygon([(CX + 27, cy - 8), (CX + 18, cy - 10), (CX + 16, cy + 30), (CX + 26, cy + 28)], fill=hair)
        # 刘海：三片尖向下
        d.polygon([(CX - 22, cy - 18), (CX - 6, cy - 24), (CX - 8, cy - 2), (CX - 18, cy - 4)], fill=hair)
        d.polygon([(CX - 8, cy - 24), (CX + 8, cy - 24), (CX + 4, cy + 0), (CX - 4, cy - 4)], fill=hair)
        d.polygon([(CX + 6, cy - 23), (CX + 22, cy - 16), (CX + 18, cy - 4), (CX + 8, cy - 2)], fill=hair)
        # 高光斜线
        d.line([(CX - 18, cy - 18), (CX - 10, cy - 8)], fill=hl, width=2)
        d.line([(CX + 10, cy - 18), (CX + 16, cy - 8)], fill=hl, width=2)
        d.line([(CX - 2, cy - 20), (CX + 2, cy - 10)], fill=hl, width=1)
        # 发带
        d.rectangle([CX - 26, cy - 26, CX + 26, cy - 22], fill=(212, 96, 92))
        d.rectangle([CX - 26, cy - 26, CX + 26, cy - 24], fill=(236, 128, 120))
    elif kind == "adventurer":
        # 短发：贴头
        d.ellipse([CX - 26, cy - 30, CX + 26, cy + 4], fill=INK)
        d.ellipse([CX - 25, cy - 29, CX + 25, cy + 3], fill=hair)
        d.polygon([(CX - 24, cy - 10), (CX - 16, cy - 12), (CX - 14, cy + 8), (CX - 24, cy + 6)], fill=hair)
        d.polygon([(CX + 24, cy - 10), (CX + 16, cy - 12), (CX + 14, cy + 8), (CX + 24, cy + 6)], fill=hair)
        # 短刘海
        d.polygon([(CX - 20, cy - 16), (CX + 4, cy - 22), (CX + 2, cy - 6), (CX - 12, cy - 6)], fill=hair)
        d.polygon([(CX + 2, cy - 22), (CX + 20, cy - 14), (CX + 14, cy - 6), (CX + 2, cy - 8)], fill=hair)
        d.line([(CX - 14, cy - 16), (CX - 6, cy - 8)], fill=hl, width=2)
        # 护额带
        d.rectangle([CX - 26, cy - 20, CX + 26, cy - 14], fill=(122, 62, 52))
        d.rectangle([CX - 26, cy - 20, CX + 26, cy - 18], fill=(158, 84, 70))
        d.rectangle([CX - 4, cy - 21, CX + 4, cy - 13], fill=(150, 116, 70))
        d.point((CX, cy - 17), fill=(240, 210, 140))
    else:
        # 光头 + 络腮胡
        d.ellipse([CX - 25, cy - 28, CX + 25, cy + 2], fill=SKIN)
        d.arc([CX - 25, cy - 28, CX + 25, cy + 2], 200, 340, fill=SKIN_S)
        # 头顶皮
        d.ellipse([CX - 22, cy - 26, CX + 22, cy - 10], fill=(226, 186, 152))
        # 胡
        d.polygon([(CX - 22, cy + 8), (CX - 14, cy + 6), (CX - 4, cy + 14), (CX, cy + 26),
                   (CX + 4, cy + 14), (CX + 14, cy + 6), (CX + 22, cy + 8),
                   (CX + 16, cy + 24), (CX, cy + 30), (CX - 16, cy + 24)], fill=hair)
        d.polygon([(CX - 12, cy + 16), (CX, cy + 22), (CX + 12, cy + 16),
                   (CX + 8, cy + 24), (CX, cy + 27), (CX - 8, cy + 24)], fill=hl)


def draw_face(d, kind, expr):
    cy = 40
    # 眼睛
    def eye(ex, mood):
        ey = cy + 5
        if mood == "smile":
            d.arc([ex - 6, ey - 5, ex + 6, ey + 4], 200, 340, fill=INK, width=2)
            return
        d.ellipse([ex - 6, ey - 6, ex + 6, ey + 6], fill=WHITE, outline=INK)
        r = 5 if mood == "surprise" else 8
        d.ellipse([ex - 5, ey - r, ex + 5, ey + r], fill=IRIS)
        d.ellipse([ex - 5, ey - r, ex + 5, ey + r], outline=IRIS_D)
        d.ellipse([ex - 2, ey - 3, ex + 2, ey + 3], fill=INK)
        d.ellipse([ex - 4, ey - r + 1, ex - 1, ey - r + 4], fill=WHITE)
        d.arc([ex - 7, ey - 8, ex + 7, ey + 3], 196, 344, fill=INK, width=2)

    mood = "smile" if expr == "smile" else ("surprise" if expr == "surprise" else "normal")
    eye(CX - 10, mood)
    eye(CX + 10, mood)

    # 眉
    if expr == "surprise":
        d.line([(CX - 16, cy - 9), (CX - 5, cy - 11)], fill=INK, width=2)
        d.line([(CX + 5, cy - 11), (CX + 16, cy - 9)], fill=INK, width=2)
    else:
        d.line([(CX - 15, cy - 9), (CX - 5, cy - 8)], fill=INK, width=2)
        d.line([(CX + 5, cy - 8), (CX + 15, cy - 9)], fill=INK, width=2)

    # 腮红
    if kind != "smith":
        d.ellipse([CX - 21, cy + 11, CX - 13, cy + 16], fill=BLUSH)
        d.ellipse([CX + 13, cy + 11, CX + 21, cy + 16], fill=BLUSH)

    # 嘴
    if kind == "smith":
        d.line([(CX - 4, cy + 20), (CX + 4, cy + 20)], fill=MOUTH, width=2)
    elif expr == "smile":
        d.arc([CX - 5, cy + 17, CX + 5, cy + 24], 20, 160, fill=MOUTH, width=2)
    elif expr == "surprise":
        d.ellipse([CX - 3, cy + 19, CX + 3, cy + 26], fill=(126, 56, 54))
    else:
        d.line([(CX - 4, cy + 21), (CX + 4, cy + 21)], fill=MOUTH, width=2)


def portrait(kind="receptionist", expr="normal"):
    pal = PAL.get(kind, PAL["receptionist"])
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    draw_body(d, kind, pal)
    # 脖子
    d.rectangle([34, 62, 46, 76], fill=SKIN)
    d.rectangle([34, 62, 46, 70], fill=SKIN_S)
    draw_head(d, kind, pal)
    draw_hair(d, kind, pal)
    draw_face(d, kind, expr)
    return img


def main():
    for kind in PAL.keys():
        for expr in ("normal", "smile", "surprise"):
            img = portrait(kind, expr)
            path = os.path.join(ART, "portraits", "%s_%s.png" % (kind, expr))
            os.makedirs(os.path.dirname(path), exist_ok=True)
            img.resize((img.width * SCALE, img.height * SCALE), Image.NEAREST).save(path)
            print("生成", os.path.basename(path), img.size)


if __name__ == "__main__":
    main()
