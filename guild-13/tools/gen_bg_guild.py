# -*- coding: utf-8 -*-
"""重画公会大厅背景：补细节，别让白墙空着。"""
import os
import random
import sys
import io

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

# 复用 gen_mono 的工具函数
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gen_mono as M


def bg_guild(w=320, h=180):
    g, d = M.canvas(w, h, 0)

    # ---- 后墙（白）+ 木板缝（黑细线）+ 顶部压暗
    d.rectangle([0, 0, w, 96], fill=255)
    for y in range(6, 96, 11):
        d.line([(0, y), (w, y)], fill=150 if y % 22 == 6 else 110)
    # 顶棚边线
    d.rectangle([0, 0, w, 5], fill=0)
    for x in range(0, w, 16):
        d.line([(x, 0), (x, 5)], fill=90)

    # ---- 左边窗（黑框白玻璃），窗外是暗的
    d.rectangle([16, 14, 62, 68], fill=0)
    d.rectangle([20, 18, 58, 64], fill=210)
    d.line([(39, 18), (39, 64)], fill=0, width=2)
    d.line([(20, 41), (58, 41)], fill=0, width=2)
    # 窗光落到地板
    d.polygon([(20, 68), (58, 68), (108, 110), (64, 110)], fill=255)
    for i in range(0, 46, 3):
        d.line([(20 + i, 68), (64 + i, 110)], fill=200)

    # ---- 右边的门（黑框，门里更暗）
    d.rectangle([276, 26, 318, 100], fill=0)
    d.rectangle([281, 31, 313, 100], fill=70)
    d.rectangle([281, 31, 313, 100], outline=0, width=2)
    d.rectangle([303, 62, 308, 68], fill=255)   # 门把手

    # ---- 委托板
    d.rectangle([100, 16, 200, 80], fill=0)
    d.rectangle([104, 20, 196, 76], fill=255)
    rnd = random.Random(3)
    for i in range(7):
        px = 110 + (i % 3) * 28
        py = 24 + (i // 3) * 18
        d.rectangle([px, py, px + 22, py + 14], fill=0)
        d.rectangle([px + 1, py + 1, px + 21, py + 13], fill=245)
        for ln in range(3):
            d.line([(px + 3, py + 4 + ln * 3), (px + 18, py + 4 + ln * 3)], fill=120)
        d.point((px + 11, py - 1), fill=0)   # 钉子

    # ---- 书架（右墙）
    d.rectangle([240, 12, 272, 88], fill=0)
    for row in range(4):
        yy = 18 + row * 17
        d.rectangle([244, yy, 268, yy + 13], fill=255)
        for bx in range(246, 266, 5):
            d.rectangle([bx, yy + 2, bx + 3, yy + 13],
                        fill=0 if (bx + row) % 2 == 0 else 150)

    # ---- 吊灯：灯罩 + 光锥
    d.rectangle([147, 0, 149, 18], fill=0)
    d.polygon([(138, 18), (158, 18), (166, 34), (130, 34)], fill=0)
    d.polygon([(140, 20), (156, 20), (162, 32), (134, 32)], fill=255)
    d.rectangle([144, 34, 152, 40], fill=255)     # 灯泡
    for i in range(0, 46, 4):
        d.polygon([(130 - i, 40 + i), (166 + i, 40 + i), (172 + i, 44 + i), (124 - i, 44 + i)],
                  fill=250 - i * 4)

    # ---- 地板（黑）+ 板缝 + 一段受光
    d.rectangle([0, 96, w, h], fill=0)
    for y in range(102, h, 9):
        d.line([(0, y), (w, y)], fill=40)
    for x in range(0, w, 26):
        d.line([(x, 96), (x - 14, h)], fill=30)

    # ---- 柜台：上面白、正面黑，边缘有阴影
    d.rectangle([34, 104, 286, 126], fill=255)
    d.rectangle([34, 104, 286, 126], outline=0, width=2)
    d.rectangle([34, 126, 286, 152], fill=0)
    for i in range(4):
        d.line([(34, 126 + i), (286, 126 + i)], fill=90 - i * 20)
    d.rectangle([34, 126, 286, 152], outline=0, width=2)
    # 柜台正面木纹
    for x in range(40, 282, 18):
        d.line([(x, 130), (x, 150)], fill=26)

    # ---- 柜台上的东西：册子、铜牌、墨水瓶
    d.rectangle([150, 92, 186, 106], fill=0)
    d.rectangle([152, 94, 184, 104], fill=255)
    d.line([(167, 94), (167, 104)], fill=0)
    d.rectangle([206, 92, 216, 106], fill=0)
    d.rectangle([208, 94, 214, 104], fill=255)
    d.rectangle([228, 96, 234, 106], fill=0)
    d.rectangle([229, 98, 233, 104], fill=120)

    # ---- 四周压暗（暗角）
    for i in range(12):
        v = 210 - i * 16
        d.rectangle([i, i, w - 1 - i, h - 1 - i], outline=v)

    img = M.dither(g)
    # 灯的光点用暖色
    return M.add_accent(img, [(x, y) for x in range(144, 153) for y in range(34, 41)])


if __name__ == "__main__":
    img = bg_guild()
    M.save(img, "bg/guild_hall.png", scale=1)
