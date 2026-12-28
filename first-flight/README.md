# 第一班飞机 —— MVP

极地观测站，15 天，行动力，关键词对话，轻战斗。
Godot 4.7.2 工程，纯 GDScript + JSON 数据驱动。

## 当前规则（2026-11-03）

- **15 天，每天 4 点行动力**：交谈 1 / 外出 2 / 修理 2 / 休息 0
- **一天只能好好谈一次心**（再点会提示明天再说）
- 关键词 6 类：关心 +3 / 工作 +2（夜里 −1）/ 过去 +6（需信任 40）/ 私人 +8（需信任 60）/ 抱怨 −3 / 禁忌 −4
- **结局门槛：信任 ≥ 65 且设备全修 3/3** → 「再排一次班」；否则「各自离开」——**撬开过真相的人，离开时标题是「这次不算等」**
- 参考曲线：10 天关心 + 5 天过去 = 70（够）；15 天只说冷 = 55（不够）

## 暗线（不想被剧透就别看）

第 8 天起、**天线 ≥ 2 的那天**会收到一段不该存在的信号（错过会顺延，不会永久丢失）。
之后一次交谈：问「过去/私人」→ 她讲出北边那个站的事（`knows_north`）；问「关心/工作」→ 她把门关上。

撬开之后，行动栏会多一个「**本子**」：值班室抽屉里那本，记着她那一百九十三天（`data/story.json` 的 `log_193`，十段）。看完再进深结局，那六句才有重量。
撬开真相的人，两种结局都会多出三到四句。

## 界面

黑顶栏（DAY / 行动力 / 体力 / 信任 / 值班·换班）、半透明深色对话框 + 名牌、药丸按钮——布局照 `_leina`（灰林）的观感做的，但**对话框改成半透明**，背景照片能透上来。

- **背景**：`art/bg.jpg` 极夜极光、`art/day.jpg` 外景（压成暮光）、`art/plane.jpg` 补给飞机——三张实拍，来源与授权见 `CREDITS.md`
- **站内场景**：`art/inside.png`——**我自己画的**（暗室、台灯、两个人），替代了原先那张 CC BY-SA 照片，发布不再受传染条款限制
- **立绘**：**不做**。目前是"背景照片 + 文字"的纪录片式表达
- 白天场景也压成暮光：设定是极夜最后半个月，没有日照

### 换成自己的素材

1. 背景放 `tundra/art/bg.jpg`（或 `.png` / `.webp`），立绘放 `tundra/art/char.png`（放了才显示）
2. 第一次放进去后，跑一次导入（否则 `load()` 返回 null）：
   ```powershell
   & "D:\dswork\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --editor --quit --path "D:\dswork\tundra"
   ```
3. 重启游戏即自动生效——代码里是"有就用、没有就跳过"，不用改脚本。

立绘显示区域在 `main.gd` 的 `char_rect.anchor_*`（默认右侧、半身、保持比例居中）。

## 怎么跑

双击 `D:\dswork\启动苔原.bat`，或：

```powershell
& "D:\dswork\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path "D:\dswork\tundra"
```

用编辑器打开改：把 `D:\dswork\tundra\project.godot` 拖进 Godot 4.7.2。

## 已经做好（MVP）

- 15 天循环，每天 6 点行动力，用完自动入夜
- 四个行动：交谈(1) / 外出(2) / 修理(2) / 休息
- **关键词对话**：输入 1–8 字 → 6 类词表判定 → 信任度增减 → 回复
  - 关心 +2、工作 +1（夜里 −1）、过去 ±3（信任 <40 变 −2）、私人 +4（信任 <60 被拒）、抱怨 −2、禁忌 −3
  - **防刷**：同一类当天第 2 次减半、第 3 次为 0
- 体力 100；外出遭遇冰原狼 → 回合制（驱赶 / 绕行 / 搏斗），体力归零 **GAME OVER**
- 信任 ≥30 / 60 / 90 解锁不同的夜谈
- 存读档：`user://save.json`（自动写在 `%APPDATA%\Godot\app_userdata\第一班飞机\`）

## 自测

```powershell
& "D:\dswork\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" `
  --headless --path "D:\dswork\tundra" --quit-after 400 -- --selftest
```

输出应包含：存档存在 / 读档 day=1 / 过夜 day=2 / 关键词 冷→2 天线→1 未知→-1 / 设备全满。

## 没做完

- 15 天走完的结局只做了「一起留下」「各自离开」两个分支判断，尚未手工走通
- 战斗只验证了代码路径，没在窗口里真打到 GAME OVER
- 夜谈文本只有 3 段，事件池只有 intro / night / repair / battle 几组

## 改内容不用碰代码

| 文件 | 改什么 |
|---|---|
| `data/keywords.json` | 词表、每类增减、回复台词、未命中兜底、提示语 |
| `data/story.json` | 所有旁白与台词（intro / night / 修好 / 战斗 / 结局） |
| `main.gd` | 规则：行动力消耗、概率、结局条件 |

## 结构

```
project.godot
main.tscn          一个 Control + main.gd
main.gd            状态机 + UI（全代码构建）+ 关键词判定 + 战斗 + 存读档
data/keywords.json
data/story.json
```

## 开发用参数

- `--selftest`：跑一遍自测（存档/读档、过夜、关键词、战斗、两个结局、Game Over、重开），打印结果后退出
- `--demo=endingA` / `--demo=endingB` / `--demo=dead`：直接跳到对应结局面板，用来检查排版

用法：`... --path "D:\dswork\tundra" -- --demo=dead`