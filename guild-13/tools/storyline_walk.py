# -*- coding: utf-8 -*-
"""主线通关演练：按真实推进顺序逐场 probe，确认每一场都能触发。

不依赖 --auto（它只会一直点第一个选项，走到一半就卡住）。
每一步给"进入这一场时应该已经有的 flag"，走完后把这一场会写入的完成 flag 补进状态。

用法：python tools/storyline_walk.py
"""
import io
import os
import subprocess
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

GODOT = r"D:\dswork\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
ROOT = r"D:\dswork\边境公会"

# (说明, 地点, 进入前的 flag, 期望场景, 演完后补进状态的完成 flag)
STEPS = [
    ("第一章 · 公会交底", "guild", {"cellar_done"}, "main1_call", {"main1_started"}),
    ("第一章 · 教堂册子", "chapel", set(), "main1_chapel", {"clue_chapel"}),
    ("第一章 · 兽人账本", "camp", set(), "main1_camp", {"clue_orc"}),
    ("第一章 · 哨塔墙", "ruins", set(), "main1_ruins", {"clue_tower"}),
    ("第一章 · 汇总", "guild", set(), "main1_summary", {"main1_done", "main2_started"}),
    ("第二章 · 问三方", "guild", {"main2_gate_seen"}, "main2_ask", {"main2_ask_done"}),
    ("第二章 · 教堂手印", "chapel", set(), "main2_token_chapel", {"token_name"}),
    ("第二章 · 兽人原话", "camp", set(), "main2_token_camp", {"token_orc"}),
    ("第二章 · 哨塔铁片", "ruins", set(), "main2_token_tower", {"token_tag"}),
    ("第二章 · 凑齐", "guild", set(), "main2_combine", {"main2_ready", "to_smith_for_key"}),
    ("第二章 · 铁匠刻号", "smithy", set(), "main2_smith", {"smith_chain_done"}),
    ("第二章 · 开门", "maze2", set(), "main2_open", {"main2_opened", "main2_ch2_done"}),
    ("第三章 · 第一夜", "maze2", set(), "ch3_night", {"ch3_night"}),
    ("第三章 · 铁匠证物", "smithy", set(), "ch3_proof_smith", {"proof_smith"}),
    ("第三章 · 教堂证物", "chapel", set(), "ch3_proof_chapel", {"proof_chapel"}),
    ("第三章 · 兽人证物", "camp", set(), "ch3_proof_orc", {"proof_orc"}),
    ("第三章 · 公会对质", "guild", set(), "ch3_confront", {"ch3_confront"}),
    ("结局 · 改账（在册）", "chapel", {"chose_register"}, "ch3_end_account", {""}),
    ("结局 · 灭灯（未归）", "gate", {"chose_unreturned"}, "ch3_end_put_out", {""}),
    ("结局 · 接灯（拿小牌）", "maze2", {"chose_take_plate"}, "ch3_end_take_lamp", {""}),
]

# 真实开局会出现的底噪 flag：登记过、地窖做过、别的支线都做完（不然它们会抢入口）
GROUND = {"registered", "cellar_done", "gate_lock_done", "forest_dog_done", "met_receptionist"}

state = set(GROUND)
bad = 0
for desc, place, need, expect, add_after in STEPS:
    state |= need
    flags = ",".join(sorted(state))
    cmd = [GODOT, "--headless", "--path", ROOT, "--quit-after", "600",
           "--", "--probe=%s:%s" % (place, flags)]
    r = subprocess.run(cmd, capture_output=True, text=True,
                       encoding="utf-8", errors="replace")
    text = (r.stdout or "") + (r.stderr or "")
    got = ""
    for line in text.splitlines():
        if "触发场景" in line:
            got = line.split("：", 1)[-1].strip()
            break
    ok = (got == expect)
    if not ok:
        bad += 1
    print(("✓ " if ok else "✗ ") + desc + ("" if ok else "   触发到 %s（应为 %s）" % (got or "无", expect)))
    if "SCRIPT ERROR" in text or "Parse Error" in text:
        bad += 1
        print("    ⚠ 这一场有 SCRIPT ERROR")
    state |= add_after

print("\n主线通关演练：%d 场，%d 处不对" % (len(STEPS), bad))
sys.exit(1 if bad else 0)
