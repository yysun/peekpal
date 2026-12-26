# PeekPal

[English](README.md) · **简体中文**

**PeekPal 让你实时看到 Codex Desktop 和 Claude Code 在做什么**（支持 macOS 和 [Windows x64 预览版](docs/reference.md#windows-x64-preview)）。

瞥一眼副屏，就知道编程助手在忙什么、改了什么、任务做完了没有。你可以在四种 Godot 视图之间切换，回放错过的进展，也可以让本地模型解释这次改动。

**在 iPhone 上也能看。** 将手机与 Mac 上的 PeekPal [配对](docs/iphone.md)，就能通过可信 Wi-Fi 观看 Plane 实时画面，手机上同样有标题、音乐以及 Kokoro 或 Qwen 语音朗读。轻点飞机可看特技和动作名称，轻点两下天空可查看未提交的更改，轻点屏幕后选择 **Fly home** 即可返航。应用没有上架 App Store，需要用 Xcode [自行构建](docs/iphone.md#developer-setup)。

[快速上手](#快速上手) · [在编程助手中使用](#在编程助手中使用) · [可选的本地 AI 解说](#可选的本地-ai-解说)

![一架橙色飞机和两架蓝色飞机飞过澳大利亚上空的热气球，上方标题写着“Agents at work · 看得见”](docs/plane.jpg)

*Plane 视图，画面使用示例数据。橙色代表 Claude Code，蓝色代表 Codex，热气球代表一次 Git 提交。*

**体验双故事演示。** 安装 Godot 4.8、Node.js 和 Git 后，在仓库根目录运行 `npm run demo`。从测试失败、重试成功到提交改动，标题会从“Agents at work · 看得见”切换到“It works. Committed! · 成功啦！”。演示使用临时项目和示例对话。提交后，飞机用垂直筋斗庆祝。演示在 20 秒后自动结束。

## 快速上手

需要 [Node.js](https://nodejs.org/) 18 或更高版本，以及 [Git](https://git-scm.com/)。

**1. 打开 PeekPal。** 在终端中进入编程助手所用的项目文件夹（必须是同一个文件夹），然后运行：

```sh
npx github:yysun/peekpal
```

首次运行时，按 **y** 允许 `npx` 安装。PeekPal 默认打开 **Plane** 视图，你可以在右下角切换，也可以在命令后写上视图名称，例如 `npx github:yysun/peekpal voyage`。

**2. 让助手做个任务，** 例如运行一项测试，然后看它工作。

**Plane** 用白点标出城市，飞近时会逐渐显示城市名。缩小到地球全景时，只显示少量间距较大的城市名。家乡进入视野时，会有琥珀色光圈和小房子标记。地图使用内置城市坐标，无需申请定位权限。

在 **Plane** 实时画面中，点击任意飞机就能让它做特技动作。按**空格键**可让所有飞机同步表演同一个特技动作。按 **Q** 让所有飞机按随机顺序同步表演全部 32 个动作。再按一次 **Q**，飞机完成当前动作后就会停止表演。按 **H** 飞回家乡，盘旋一圈后自动继续旅行；再按一次可提前离开。在 **Settings → Home** 中选择家乡。返航和空闲飞行默认使用系统时区的主要城市。如果时区没有对应城市，飞机会沿原路线飞行，直到你选好城市。

四个实时视图都有背景音乐，音乐随工作状态变化，切换视图时继续播放。启动时从管弦乐、爵士放克和复古合成器三套配乐中等概率随机选取一套，播完另外两套后才会重复。在 Plane 中按 **Q** 切换到特技表演配乐。手动触发特技、开始返航、提交代码和发送消息时，Plane 会播放不同的提示音。按 **M** 同时静音或恢复音乐和音效，按 **−** 或 **+** 调节整体音量。按 **Esc** 或点击齿轮打开设置，可选择所在城市、分别调节音乐和音效音量、选择 Ollama 标题的语言、决定显示哪些消息，并查看所有按键。

按 **V** 可用英语或普通话朗读新标题。朗读默认关闭，可直接使用电脑自带的语音。在 macOS 上还可以安装更自然的 [Kokoro 或 Qwen 语音](docs/skill.md#spoken-headlines)，同样在本机运行。

**3. 回放错过的进展。** 按 **1**、**2** 或 **3**，分别回放最近一小时、一天或一周的活动。按**空格键**暂停或继续，按 **Esc** 返回实时画面。

关闭窗口即可停止查看。

首次启动时，如果本机没有 Godot 4.8，PeekPal 会自动下载并验证。如需 AI 解说，请安装本地聊天模型并启动 [Ollama](https://ollama.com/)。参见[终端命令说明](docs/skill.md#from-a-terminal)。

**Windows x64 目前是预览版，** 还没有在 Windows 电脑上实际测试过，可能无法启动或部分功能异常。请先查看[运行要求和已知限制](docs/reference.md#windows-x64-preview)。

## 在编程助手中使用

安装 PeekPal 技能后，不用离开 Codex Desktop 或 Claude Code 就能打开同一个窗口。将下面这段话粘贴到编程助手：

```text
安装 PeekPal 技能：https://github.com/yysun/peekpal/tree/main/skills/peekpal
```

然后在 Claude Code 中输入 `/peekpal`，或在 Codex 中输入 `用 $peekpal 查看当前项目的进展`。你也可以让助手切换视图。如果找不到技能，请重启编程助手。也可以选择[其他安装方式](docs/skill.md#install)。

## 四种视图

| 视图 | 画面 | 失败 | Git 提交 |
| --- | --- | --- | --- |
| **Plane** | 多个任务同时进行时，飞机编队环绕小地球飞行。 | 雷雨云 | 热气球 |
| **Voyage** | 飞船在太空中飞行。每次调用工具，都会点亮一颗星。 | 红星 | 行星 |
| **Kart** | 赛车穿过公园。每次调用工具，都会撞碎玻璃方块。 | 红色方块 | 金色奖杯 |
| **Living Type** | 用文字显示进展。有更新的句子会散成光点，再在原处组成新句子。 | 红色文字 | 绿色文字 |

屏幕顶部显示哪个助手正在工作、正在做什么。

## 可选的本地 AI 解说

默认情况下，PeekPal 直接显示两个助手的进度消息。想看摘要时，打开视图选择器旁的 **No Ollama** 菜单，选择已安装的本地模型。模型会总结本项目的 Codex 和 Claude Code 会话。PeekPal 会按项目记住你选择的模型。选择模型后，PeekPal 启动时会读取已保存的摘要，不会连接 Ollama。Plane 启动时会显示上次保存的标题和主题。发送消息后，它们会保留到下一次更新。只有助手的新进度消息或最终答复才会触发更新。你的消息仅用作上下文。

- **标题**概括刚刚发生的变化。
- 标题旁**最多显示四个标签**，列出你最近在做的事。这些主题可以跨多次更新保留，其中一些可能已经完成。
- **Living Type** 展开每个主题，列出有哪些变化、还有哪些问题待解决。

## 隐私与运行要求

在 Mac 上点击 [Pair iPhone](docs/iphone.md)，可通过可信 Wi-Fi 在手机上显示 Codex 和 Claude Code 的实时进度、摘要标题和最多四个主题、已开启的消息预览与工具标签、活动和 Git 统计。手机还会收到预估费用，以及你选定的城市或 Mac 所在时区的主要城市。Mac 不会发送设备定位信息。iPhone 应用没有上架 App Store，需要用 Xcode [自行构建并签名](docs/iphone.md#developer-setup)。共享默认关闭。配对后，重新打开该工作区会自动恢复共享，直到你手动停止。

PeekPal 读取所选工作区的本地会话，进度消息可能出现在屏幕上。Plane、Voyage 和 Living Type 还会显示[你所发消息的开头](docs/skill.md#your-messages-on-screen)，可以在设置中关闭。开启朗读后，周围的人可能听到项目内容。同一仓库中其他 Git 工作树的提交也会触发画面特效。

启用解说后，PeekPal 会将 Codex 和 Claude Code 会话中的用户请求、进度消息、答复、活动数据和上一版摘要发送给本机的 Ollama。首次生成摘要时还会附上 README 摘录。最新摘要保存在 `~/.peekpal/skills/` 下。

## 更多文档

[技能安装与操作](docs/skill.md) · [技术参考](docs/reference.md) · [技能开发](docs/skill.md#development) · [更新日志](CHANGELOG.md)

## 许可证

PeekPal 采用 [MIT 许可证](LICENSE)。[Kenney Car Kit](skills/peekpal/kart/kit/License.txt) 沿用其原有许可证。
