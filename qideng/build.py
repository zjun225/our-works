# -*- coding: utf-8 -*-
"""把 src/ 里的三段拼成单文件游戏。改完源码跑：python build.py"""
import os, shutil, sys

ROOT = os.path.dirname(os.path.abspath(__file__))
SRC  = os.path.join(ROOT, "src")
PARTS = ["01-shell.html", "02-data.js", "03a-story.js", "03-engine.js"]

def build():
    buf = []
    for p in PARTS:
        path = os.path.join(SRC, p)
        if not os.path.exists(path):
            sys.exit(f"缺文件: {path}")
        buf.append(open(path, encoding="utf-8").read())
    html = "\n".join(buf)

    outs = [
        os.path.join(ROOT, "build", "qideng.html"),   # 版本产物
        os.path.join(ROOT, "game.html"),               # 目录内直接可开
        r"D:\dswork\qideng.html",                      # 快捷方式指向的英文路径
    ]
    for o in outs:
        os.makedirs(os.path.dirname(o), exist_ok=True)
        open(o, "w", encoding="utf-8").write(html)
    print(f"构建完成 {round(len(html.encode('utf-8'))/1024,1)} KB -> {len(outs)} 处")
    for o in outs:
        print("  ", o)

if __name__ == "__main__":
    build()
