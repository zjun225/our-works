# -*- coding: utf-8 -*-
"""修复审计发现的数据问题：

1. do 里写成 {"flag_xxx": true} 的，统一改成 {"flag": "flag_xxx"}
2. 缺 risk/tendency 的选项，按效果补一个合理的（不是瞎填，按有没有代价判断）
"""
import glob
import io
import json
import os
import sys

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8", errors="replace")

STORY = r"D:\dswork\边境公会\data\story"


def guess_style(ch):
    """按效果猜风险与倾向。"""
    eff = ch.get("do") or {}
    if "check" in ch:
        return None, None
    # 有伤血/耗资源的 → 高风险
    risky = any(k in eff and isinstance(eff[k], (int, float)) and eff[k] < 0
                for k in ("hp", "mp", "oil", "salt", "people", "morale"))
    # 带钱的 → 交涉；带 flag 的 → 观察
    tendency = "观察"
    t = ch.get("t", "")
    for word, tend in (("问", "交涉"), ("说", "交涉"), ("劝", "交涉"), ("谈", "交涉"),
                       ("打", "战斗"), ("砍", "战斗"), ("冲", "战斗"), ("跳", "战斗"),
                       ("看", "观察"), ("听", "观察"), ("照", "观察"), ("摸", "观察"), ("查", "观察")):
        if word in t:
            tendency = tend
            break
    risk = "高" if risky else ("中" if tendency == "战斗" else "低")
    return risk, tendency


fixed_flags = 0
fixed_style = 0
for f in sorted(glob.glob(os.path.join(STORY, "*.json"))):
    d = json.load(open(f, encoding="utf-8"))
    changed = False
    for sid, sc in d.items():
        for ch in sc.get("choices", []):
            eff = ch.get("do")
            if isinstance(eff, dict):
                new_eff = {}
                for k, v in eff.items():
                    if k.startswith("flag_") and v is True:
                        new_eff["flag"] = k
                        fixed_flags += 1
                        changed = True
                    else:
                        new_eff[k] = v
                # 多个 flag_xxx 时保留最后一个的名字，其余丢弃（本就不该这样写）
                ch["do"] = new_eff
            if "check" not in ch:
                risk, tend = guess_style(ch)
                if risk and "risk" not in ch:
                    ch["risk"] = risk
                    fixed_style += 1
                    changed = True
                if tend and "tendency" not in ch:
                    ch["tendency"] = tend
                    changed = True
    if changed:
        json.dump(d, open(f, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
        print("修好", os.path.basename(f))

print("修 flag 写法：", fixed_flags, "处")
print("补 risk：", fixed_style, "处")
