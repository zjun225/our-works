#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""AI 离线沙盒推演系统 v3.0 —— 一场会崩的梦。

单次潜入推演，三个数值决定你能不能用“醒着”的方式走出这个梦：

  生命 HP     被物理引擎弹飞、被安保打成筛子都会掉；归零 = 看门狗重启。
  警戒 ALERT  开枪、硬闯、被前台记住脸都会涨；满 100 = 安保围捕。
  稳定 STAB   梦境自身的稳定度；穿模、走捷径都会消耗，归零 = 强制醒来。

每次行动用 2d6 + 修正 对抗难度。失败不再直接 Game Over，而是付出数值代价，
所以“硬闯”不是死路，只是会让你带着更少的血去面对后面的事。

结局：胜利 / 重伤逃脱 / 被捕 / 看门狗 / 强制醒来 / 隐藏的清醒梦。
"""

import argparse
import os
import random
import sys
import time
from dataclasses import dataclass, field

# ---------------------------------------------------------------- 终端

if os.name == "nt":
    os.system("")  # 让 Windows 控制台解析 ANSI 颜色


class C:
    INFO = "\033[92m"
    WARN = "\033[93m"
    ERR = "\033[91m"
    SYS = "\033[96m"
    ACT = "\033[95m"
    DIM = "\033[90m"
    RESET = "\033[0m"


TYPE_DELAY = 0.012


def say(text="", slow=False):
    if not slow or TYPE_DELAY <= 0:
        print(text)
        return
    for char in text:
        sys.stdout.write(char)
        sys.stdout.flush()
        time.sleep(TYPE_DELAY)
    print()


def log(level, message):
    timestamp = time.strftime("%H:%M:%S")
    color = {
        "INFO": C.INFO,
        "WARN": C.WARN,
        "ERROR": C.ERR,
        "SYS": C.SYS,
    }.get(level, C.INFO)
    print(f"{C.DIM}[{timestamp}]{C.RESET} {color}[{level}]{C.RESET} {message}")


def bar(value, width=18):
    filled = max(0, min(width, round(value / 100 * width)))
    return "█" * filled + "░" * (width - filled)


# ---------------------------------------------------------------- 状态


@dataclass
class State:
    hp: int = 100
    alert: int = 0
    stab: int = 100
    weapon: bool = True
    items: set = field(default_factory=set)
    flags: set = field(default_factory=set)


class Ending(Exception):
    def __init__(self, key):
        super().__init__(key)
        self.key = key


def show_stats(state):
    hp_color = C.ERR if state.hp <= 30 else C.INFO
    alert_color = C.WARN if state.alert >= 60 else C.INFO
    stab_color = C.WARN if state.stab <= 40 else C.INFO
    print(
        f"\n{C.DIM}  生命{C.RESET} {hp_color}{bar(state.hp)}{C.RESET} {state.hp:3d}"
        f"   {C.DIM}警戒{C.RESET} {alert_color}{bar(state.alert)}{C.RESET} {state.alert:3d}"
        f"   {C.DIM}稳定{C.RESET} {stab_color}{bar(state.stab)}{C.RESET} {state.stab:3d}"
    )


def change(state, hp=0, alert=0, stab=0, why=""):
    if hp:
        state.hp = max(0, min(100, state.hp + hp))
    if alert:
        state.alert = max(0, min(100, state.alert + alert))
    if stab:
        state.stab = max(0, min(100, state.stab + stab))

    parts = []
    if hp:
        parts.append(f"{'生命 -' if hp < 0 else '生命 +'}{abs(hp)}")
    if alert:
        parts.append(f"警戒 {alert:+d}")
    if stab:
        parts.append(f"稳定 {stab:+d}")
    if parts:
        level = "WARN" if (hp < 0 or alert > 0 or stab < 0) else "INFO"
        prefix = f"{why}：" if why else ""
        log(level, prefix + "，".join(parts))


def check_state(state):
    if state.hp <= 0:
        raise Ending("death")
    if state.alert >= 100:
        raise Ending("caught")
    if state.stab <= 0:
        raise Ending("awake")


def roll(mod=0):
    a, b = random.randint(1, 6), random.randint(1, 6)
    return a + b + mod, f"{a}+{b}"


def check(state, dc, mod=0, label="行动"):
    total, dice = roll(mod)
    ok = total >= dc
    verdict = f"{C.INFO}成功{C.RESET}" if ok else f"{C.ERR}失败{C.RESET}"
    print(f"{C.DIM}  〔{label}〕 2d6 {dice} {mod:+d} = {total} vs 难度 {dc} → {verdict}")
    return ok


def ask(options, prompt=None):
    print()
    for index, option in enumerate(options, 1):
        print(f"  {C.ACT}[{index}]{C.RESET} {option}")
    hint = prompt or f"输入指令 (1-{len(options)})"
    while True:
        raw = input(f"\n{C.SYS}>> {hint}: {C.RESET}").strip()
        if raw.isdigit() and 1 <= int(raw) <= len(options):
            return int(raw)
        print(f"{C.ERR}无效指令，请重新输入。{C.RESET}")


EVENTS = [
    ("巡逻无人机从走廊尽头飞过，你贴着墙屏住呼吸。", 0, 7, 0),
    ("系统正在加载贴图，世界闪了一下，你趁机挪了两步。", 0, -4, -6),
    ("一队保洁 NPC 推着车经过，把你挤进了监控死角。", 0, -3, 0),
    ("脚下的地板有块没渲染完的虚空，你崴了一下。", -10, 0, -4),
    ("广播开始循环播放《员工守则》，你的听觉模块有点过载。", 0, 6, -4),
    ("一只猫从天花板掉下来，正好砸在你肩上。它没有眼睛。", -8, 0, -7),
]


def maybe_event(state):
    if random.random() > 0.35:
        return
    text, hp, alert, stab = random.choice(EVENTS)
    print(f"\n{C.DIM}— 随机事件 —{C.RESET}")
    say(text)
    change(state, hp=hp, alert=alert, stab=stab, why="事件")
    check_state(state)


def scene_start(state, name):
    change(state, stab=-(12 + state.alert // 30), why="梦境时钟")
    check_state(state)
    say(f"\n{'─' * 56}")
    say(f"{C.SYS}【{name}】{C.RESET}")
    show_stats(state)


# ---------------------------------------------------------------- 场景


def scene_intro(state):
    say("=== AI 离线沙盒推演系统 v3.0 ===", slow=True)
    say("正在加载地图 [台湾_Topo.json] ...", slow=True)
    say("正在生成任务目标：单人潜入摩天大厦配电室 ...", slow=True)
    say("正在分配初始武器：[M16_Assault_Rifle] ...", slow=True)
    log("INFO", "梦境推演开始，寻路算法已启动。")
    log("WARN", "检测到障碍：目标建筑与你之间隔了一道墙。")


def scene_wall(state):
    scene_start(state, "第一幕 · 那道墙")
    say("墙不高，但你的碰撞体积看起来不太配合。")
    say("墙角有个消防通道的铁门，虚掩着。")

    choice = ask([
        "硬核撞墙，试试物理引擎的容忍度",
        "绕去消防通道，先把自己裹严实",
    ])

    if choice == 1:
        if check(state, 9, label="撞墙"):
            say("墙塌了半边。你从粉尘里走出来，动作很帅，代价是肩膀。")
            change(state, hp=-12, alert=5, stab=-10, why="物理碰撞")
        else:
            say("你被弹回了人行道，连滚三圈。世界闪了一下，像卡帧。")
            change(state, hp=-28, alert=10, stab=-12, why="反弹")
    else:
        if check(state, 7, mod=1, label="伪装"):
            say("你把自己打扮成了嘉豪。伪装协议生效，连影子都显得无害。")
            state.items.add("disguise")
            change(state, alert=-6, stab=4, why="伪装")
        else:
            say("你裹得像个可疑人员，路过的外卖小哥多看了你两眼。")
            state.items.add("disguise")
            change(state, alert=8, why="伪装失败")

    check_state(state)
    maybe_event(state)


def scene_reception(state):
    scene_start(state, "第二幕 · 大堂前台")
    say("大堂很亮，地砖能照出你的脸。")
    say("一个前台 NPC 突然揪住了你的衣领：")
    say("“先生你不要走消防通道，给我走电梯的啦！”", slow=True)
    log("SYS", "机车语音包加载完毕。")

    choice = ask([
        "掏兜里的 M16，直接物理说服",
        "顺从前台，慢慢走向电梯",
    ])

    if choice == 1:
        change(state, alert=30, why="亮枪")
        if check(state, 10, mod=2 if state.weapon else 0, label="制服"):
            say("前台被按在了桌子底下。大堂安静了半秒，然后警报灯开始转。")
            state.flags.add("receptionist_down")
            change(state, stab=-10, why="强制中断")
        else:
            say("前台尖叫着钻进了柜台。你挨了两发橡皮弹，还被记住了脸。")
            change(state, hp=-25, alert=18, why="交火")
    else:
        if check(state, 8, mod=1 if "disguise" in state.items else 0, label="交涉"):
            say("你笑着点头，前台顺手塞给你一张访客卡。")
            state.items.add("badge")
            change(state, alert=-2, why="顺利")
        else:
            say("前台盯着你看了很久，最后在你胸前贴了张“重点观察”的贴纸。")
            change(state, alert=12, why="被记住")

    check_state(state)
    maybe_event(state)


def scene_scanner(state):
    scene_start(state, "第三幕 · 安检门")
    say("安检门亮着红光，正在扫描你的武器槽。")
    log("ERROR", "检测到高权限验证机制：安检门。")

    choice = ask([
        "正常排队，等它扫完",
        "利用穿模 Bug，在门口跳一下",
    ])

    if choice == 1:
        mod = 3 if "badge" in state.items else 0
        if check(state, 10, mod=mod, label="过检"):
            say("安检门绿灯放行。你的 M16 在背包里一声不吭。")
            change(state, alert=2, why="登记")
        else:
            say("传送带停了。两名安保把你带到一边，M16 被收进了证物箱。")
            state.weapon = False
            change(state, alert=22, stab=-8, why="武器被收")
    else:
        if check(state, 11, label="穿模"):
            say("你在安检门口起跳，整个人卡进了判定框。")
            log("WARN", "前台 NPC 逻辑死锁：安检门坏了 → 放行。")
            change(state, stab=-14, why="Bug 消耗稳定度")
        else:
            say("你跳得太早，落下来时刚好被门夹住。安保把你拖了出来。")
            change(state, hp=-18, alert=22, stab=-8, why="穿模失败")

    check_state(state)
    maybe_event(state)


def scene_elevator(state):
    scene_start(state, "第四幕 · 电梯")
    say("电梯里已经有人了。")
    log("INFO", "实体扫描：安保部 · 优质战士。")
    say("他看了你一眼，似乎想搭话。")

    choice = ask([
        "先下手为强，拔枪火拼",
        "放松下来，跟他唠嗑",
    ])

    if choice == 1:
        if check(state, 12, mod=2 if state.weapon else 0, label="近身"):
            say("他倒得很快，快到电梯都还没到十楼。你从他身上摸到了两个弹匣。")
            state.items.add("ammo")
            change(state, hp=-10, alert=15, why="电梯斗殴")
        else:
            say("他是“优质战士”。你被瞬秒，靠电梯门开的一瞬间滚了出去。")
            change(state, hp=-30, alert=18, why="被压制")
    else:
        if check(state, 6, label="唠嗑"):
            say("你们聊了聊加班、KPI 和这栋楼的空调。他掏出一张顶楼地形图给你。")
            state.items.add("map")
            change(state, alert=3, why="留下印象")
        else:
            say("你话太多，他起了疑心，但还是把地形图落在了你脚边。")
            state.items.add("map")
            change(state, alert=12, why="被怀疑")

    check_state(state)
    maybe_event(state)


def scene_rooftop(state):
    scene_start(state, "第五幕 · 楼顶")
    say("风很大。直升机的声音从远处压过来。")
    log("WARN", "检测到高威胁实体 ×4：美国特种部队小队。")

    options = [
        "躲进消防通道，等他们先动",
        "抢占制高点，利用地形反击",
    ]
    lucid_ready = (
        "map" in state.items
        and "disguise" in state.items
        and state.alert <= 25
        and state.hp >= 60
    )
    if lucid_ready:
        options.append("停下来，仔细看看这个世界的边缘")

    choice = ask(options)

    if choice == 1:
        say("你缩进消防通道。战术核弹的冲击波从门缝里挤进来。")
        change(state, hp=-25, alert=25, stab=-12, why="正面硬吃")
        say("通道塌了一半，你被推到了楼顶边缘，只剩下开火这一个选项。")
        resolve_final(state, penalty=-2)
    elif choice == 2:
        resolve_final(state, penalty=0)
    else:
        raise Ending("lucid")


def resolve_final(state, penalty=0):
    power = 4 + penalty
    if state.weapon:
        power += 2
    if "map" in state.items:
        power += 2
    if "ammo" in state.items:
        power += 1

    say("你把准星压在他们之间的空隙上。")
    if check(state, 13, mod=power, label="交火"):
        raise Ending("win")
    if state.hp > 0:
        raise Ending("escape")
    raise Ending("death")


# ---------------------------------------------------------------- 结局


def ending(key, state):
    print("\n" + "=" * 56)
    if key == "death":
        log("ERROR", "系统保护性崩溃：生命体征归零。")
        log("SYS", "看门狗定时器触发，强制杀死梦境进程（Kill -9）。")
        say(f"\n{C.ERR}[系统重启] 你醒了。心跳很快，但身上没有伤。{C.RESET}")
        verdict = "看门狗"
    elif key == "caught":
        log("ERROR", "警戒值拉满：整栋楼的安保都在往你这边跑。")
        log("SYS", "梦境进程被隔离，等待人工审查。")
        say(f"\n{C.ERR}[隔离] 你被按在地上。梦在这里断了，像被人按了暂停。{C.RESET}")
        verdict = "被捕"
    elif key == "awake":
        log("ERROR", "梦境稳定度归零，场景开始逐块卸载。")
        say(f"\n{C.ERR}[强制醒来] 天花板先消失了，然后是地板。{C.RESET}")
        verdict = "强制醒来"
    elif key == "win":
        log("INFO", "高打低，优势在我！成功歼灭美国特种部队四人小队。")
        log("WARN", "但是……你的逻辑模块因为处理了过于离谱的剧情，导致内存溢出。")
        say(f"\n{C.ERR}[系统重启] 你被强制踢出了沙盒。{C.RESET}")
        verdict = "胜利"
    elif key == "escape":
        log("WARN", "你打空了最后一个弹匣，从楼顶边缘滑了下去。")
        log("SYS", "坠落触发了缓冲判定，梦境把你弹回了床上。")
        say(f"\n{C.WARN}[重伤逃脱] 你醒了，浑身是汗，肩膀还在隐隐作痛。{C.RESET}")
        verdict = "重伤逃脱"
    else:
        say(f"\n{C.SYS}你没有举枪，也没有躲。{C.RESET}")
        say("你走到楼顶边缘，伸手去碰那道不该存在的边界。", slow=True)
        say("指尖穿了过去。风停了，直升机停了，连时间戳都停了。")
        log("SYS", "梦境内核检测到异常：观察者已觉醒。")
        say(f"\n{C.ACT}[清醒梦] 你意识到自己在做梦。这一次，规则由你来写。{C.RESET}")
        verdict = "清醒梦"

    print("\n" + "-" * 56)
    print(
        f"  结局：{C.ACT}{verdict}{C.RESET}    "
        f"生命 {state.hp} / 警戒 {state.alert} / 稳定 {state.stab}"
    )
    if state.items:
        names = {
            "disguise": "伪装",
            "badge": "访客卡",
            "map": "顶楼地形图",
            "ammo": "备用弹匣",
        }
        carried = "、".join(names.get(item, item) for item in sorted(state.items))
        print(f"  带回：{carried}")
    print("-" * 56)
    say(f"{C.ACT}DragonWhisper_Quin：这梦有点意思，下次再进去看看。{C.RESET}\n")


# ---------------------------------------------------------------- 入口


def play_once(state):
    scene_intro(state)
    scene_wall(state)
    scene_reception(state)
    scene_scanner(state)
    scene_elevator(state)
    scene_rooftop(state)


def main():
    parser = argparse.ArgumentParser(description="AI 离线沙盒推演系统 v3.0")
    parser.add_argument("--seed", type=int, default=None, help="固定随机种子，方便复现")
    parser.add_argument("--fast", action="store_true", help="关闭打字机效果")
    args = parser.parse_args()

    global TYPE_DELAY
    if args.fast:
        TYPE_DELAY = 0

    run = 0
    while True:
        run += 1
        if args.seed is not None:
            random.seed(args.seed + run - 1)

        state = State()
        try:
            play_once(state)
        except Ending as result:
            ending(result.key, state)
        except KeyboardInterrupt:
            print(f"\n\n{C.ERR}系统已手动终止。{C.RESET}")
            sys.exit(1)
        except EOFError:
            print()
            sys.exit(0)

        try:
            again = input(
                f"{C.SYS}>> 再来一局？{C.RESET}"
                f"{C.DIM}（r 重开 / 直接回车退出）{C.RESET}: "
            ).strip().lower()
        except (EOFError, KeyboardInterrupt):
            print()
            sys.exit(0)

        if again not in ("r", "y"):
            break
        print(f"\n{C.DIM}—— 第 {run + 1} 局 ——{C.RESET}")


if __name__ == "__main__":
    main()
