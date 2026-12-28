# -*- coding: utf-8 -*-
"""打试玩版：导出 Windows exe（需要已安装 4.7.2 导出模板）+ 附试玩说明 + 压成 zip。

用法：python tools/package_demo.py
产物：build/十三号公会证_试玩版/ 与 build/十三号公会证_试玩版.zip
"""
import io
import os
import shutil
import subprocess
import sys
import zipfile

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = r"D:\dswork\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
BUILD = os.path.join(ROOT, "build")
OUT_DIR = os.path.join(BUILD, "十三号公会证_试玩版")
ZIP_PATH = os.path.join(BUILD, "十三号公会证_试玩版.zip")

os.makedirs(BUILD, exist_ok=True)

# 1) 导出
exe_out = os.path.join(BUILD, "十三号公会证.exe")
print("导出中…")
r = subprocess.run(
    [GODOT, "--headless", "--path", ROOT, "--export-release", "Windows Desktop", exe_out],
    capture_output=True, text=True, encoding="utf-8", errors="replace",
)
tail = "\n".join((r.stdout or "").splitlines()[-6:])
print(tail)
if not os.path.exists(exe_out):
    print("❌ 导出失败：没有生成 exe")
    print(r.stderr[-1500:] if r.stderr else "")
    sys.exit(1)
print("exe 大小 %.1f MB" % (os.path.getsize(exe_out) / 1e6))

# 2) 组装目录
if os.path.isdir(OUT_DIR):
    shutil.rmtree(OUT_DIR)
os.makedirs(OUT_DIR)
for f in ("十三号公会证.exe",):
    shutil.copy2(os.path.join(BUILD, f), os.path.join(OUT_DIR, f))
# 分离 pck（若导出时未 embed）
pck = os.path.join(BUILD, "十三号公会证.pck")
if os.path.exists(pck):
    shutil.copy2(pck, os.path.join(OUT_DIR, "十三号公会证.pck"))
shutil.copy2(os.path.join(ROOT, "试玩说明.md"), os.path.join(OUT_DIR, "试玩说明.md"))

# 3) 压 zip
print("打包 zip…")
if os.path.exists(ZIP_PATH):
    os.remove(ZIP_PATH)
with zipfile.ZipFile(ZIP_PATH, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
    for name in os.listdir(OUT_DIR):
        z.write(os.path.join(OUT_DIR, name), arcname=os.path.join("十三号公会证_试玩版", name))
print("✅ 完成：%s（%.1f MB）" % (ZIP_PATH, os.path.getsize(ZIP_PATH) / 1e6))
for name in sorted(os.listdir(OUT_DIR)):
    p = os.path.join(OUT_DIR, name)
    print("   %-28s %.1f MB" % (name, os.path.getsize(p) / 1e6))
