# -*- coding: utf-8 -*-
"""全量自检：把游戏所有入口跑一遍，收集 SCRIPT ERROR 与异常。

覆盖：自测 / 自动跑 / 六个面板 / 战斗胜 / 战斗败 / 各场景探针 / 存读档兼容。
"""
import io
import os
import re
import subprocess
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

GODOT = r"D:\dswork\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
ROOT = r"D:\dswork\边境公会"
SAVE = os.path.join(os.environ["APPDATA"], "Godot", "app_userdata", "十三号公会证", "save1.json")

CASES = [
    ("自测", ["--selftest"], True),
    ("自动跑 8 步", ["--auto=8"], True),
    ("面板 状态", ["--panel=status"], False),
    ("面板 背包", ["--panel=bag"], False),
    ("面板 领地", ["--panel=domain"], False),
    ("面板 法则", ["--panel=law"], False),
    ("面板 上帝视角", ["--panel=god"], False),
    ("面板 地图", ["--panel=map"], False),
    ("面板 区域档案", ["--panel=region"], False),
    ("面板 镇图", ["--panel=town"], False),
    ("镇图点击进地点", ["--panel=town", "--townclick=集市"], False),
    ("面板 委托", ["--panel=quests"], False),
    ("面板 见闻", ["--panel=notes"], False),
    ("面板 参考图鉴(创建界面)", ["--panel=gazetteer"], False),
    ("战斗胜利路径", ["--fight"], True),
    ("战斗失败路径", ["--fightlose", "--fate=3"], False),
    ("探针 公会", ["--probe=guild:registered"], True),
    ("探针 旅店", ["--probe=inn:registered,cellar_started"], True),
    ("探针 林边", ["--probe=forest:registered"], True),
    ("探针 集市", ["--probe=market:registered"], True),
    ("探针 灰桥", ["--probe=river:registered"], True),
    ("探针 铁匠铺", ["--probe=smithy:registered"], True),
    ("探针 小教堂", ["--probe=chapel:registered"], True),
    ("探针 旧哨塔", ["--probe=ruins:registered"], True),
    ("探针 深层一层", ["--probe=maze1:registered"], True),
    ("探针 深层二层", ["--probe=maze2:registered,entered_first_layer"], True),
    ("探针 荒原边缘", ["--probe=camp:registered"], True),
    ("探针 第三章第一夜", ["--probe=maze2:main2_ch2_done"], True),
    ("探针 公会对质", ["--probe=guild:ch3_night,proof_smith"], True),
    ("结局 改账（在册）", ["--probe=chapel:chose_register"], True),
    ("结局 灭灯（未归）", ["--probe=gate:chose_unreturned"], True),
    ("结局 接灯（拿小牌）", ["--probe=maze2:chose_take_plate"], True),
]

errors = {}
for name, args, headless in CASES:
    cmd = [GODOT, "--path", ROOT, "--quit-after", "900"]
    if headless:
        cmd.insert(1, "--headless")
    cmd += ["--"] + args
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8",
                           errors="replace", timeout=120)
        text = (r.stdout or "") + (r.stderr or "")
    except subprocess.TimeoutExpired:
        text = "TIMEOUT"
    bad = [l.strip() for l in text.splitlines()
           if "SCRIPT ERROR" in l or "Parse Error" in l or "Invalid access" in l
           or "Nonexistent function" in l or l.strip() == "TIMEOUT"]
    if bad:
        errors[name] = sorted(set(bad))[:6]
    print(("✗ " if bad else "✓ ") + name + (("  " + str(len(bad)) + " 条错") if bad else ""))

print("\n=== 错误明细 ===")
if not errors:
    print("没有 SCRIPT ERROR")
for k, v in errors.items():
    print("[" + k + "]")
    for line in v:
        print("   ", line)

# 存读档兼容：造一个缺字段的老存档
import json
if os.path.exists(SAVE):
    d = json.load(open(SAVE, encoding="utf-8"))
    for key in ("gender", "ep", "ep_max", "trait", "hobby", "skill", "talent"):
        d.get("hero", {}).pop(key, None)
    d.pop("relations", None)
    json.dump(d, open(SAVE, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    r = subprocess.run([GODOT, "--headless", "--path", ROOT, "--quit-after", "600", "--", "--panel=status"],
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    text = (r.stdout or "") + (r.stderr or "")
    bad = [l.strip() for l in text.splitlines() if "SCRIPT ERROR" in l or "Invalid access" in l]
    print("\n=== 老存档兼容（去掉 gender/ep/relations 后开状态面板）===")
    print("✗ 崩了：" + str(sorted(set(bad))[:3]) if bad else "✓ 正常打开")
