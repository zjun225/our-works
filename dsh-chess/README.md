# 国际象棋 · DSH 插件

在 DSH 的侧边栏里多一个「国际象棋」入口，点开就是一张棋盘。

- 人机对战（三档棋力，你执白、余晚执黑）或双人对弈
- 点棋子，再点要去的格子：点 = 可走，圈 = 可吃，红底 = 将军
- 3D 视角：干净的黑白棋盘（米白 + 炭黑，无纹理）、透视倾斜、厚板边、金铜色金属光泽边框（CSS 渐变）；棋子是 lichess 的 Staunton「Metal」3D 渲染图（MIT，James Clarke，见 `pieces/CREDITS.md`，已 base64 进 client.js）——白方银白、黑方黑钢，带透明底与投影；悬停/选中会浮起来；翻转棋盘时象、马用 Flipped 版
- 音效：走子、吃子、选子、摆盘用的是 el_boss 的 CC0 真实录音（木棋盘，见 `sounds/CREDITS.md`，已 base64 进 client.js）；将军/升变/胜负在录音上叠合成提示音。标题右边「音效 开/关」控制
- 悔棋、翻转棋盘、提示、兵升变
- 不保留「最后一步」浅黄高亮：落子后立刻清掉，没有任何延迟；选中框和可走点单独显示
- 王车易位、吃过路兵、将死、逼和、三次重复局面、五十回合、子力不足
- 棋局自动存在这台机器的浏览器 localStorage 里，切走再回来还在
- 纯前端，不联网，不发请求

包名 `dsh-plugin-chess`，只出 Client 半边（`client.js`），Host 半边（`index.js`）是空的。源码在 [zjun225/our-works 的 dsh-chess](https://github.com/zjun225/our-works/tree/main/dsh-chess)。
