# PeekPal

[English](README.md) · **简体中文**

**PeekPal 让你实时看到 Codex Desktop 和 Claude Code 在做什么**（支持 macOS 和 [Windows x64 预览版](docs/reference.md#windows-x64-preview)）。

瞥一眼副屏，就知道编程助手在忙什么、改了什么、任务做完了没有。你可以在四种 Godot 视图之间切换，回放错过的进展，也可以让本地模型解释这次改动。

**在 iPhone 上观看。** [将 iPhone 与 Mac 配对](docs/iphone.md)，即可通过 Wi-Fi 实时观看 Plane 画面。需要用 Xcode [自行构建应用](docs/iphone.md#developer-setup)。

[快速上手](#快速上手) · [在编程助手中使用](#在编程助手中使用) · [可选的本地 AI 解说](#可选的本地-ai-解说)

![一架橙色飞机和两架蓝色飞机飞过澳大利亚上空的热气球，上方标题写着“Agents at work · 看得见”](docs/plane.jpg)

*Plane 视图，画面使用示例数据。橙色代表 Claude Code，蓝色代表 Codex，热气球代表一次 Git 提交。实时观看时，在桌面端点击或在 iPhone 上轻点代表提交的热气球，就能戳破它。*

在 Plane 实时视图中，桌面端按 **P**，iPhone 上轻点 **Photo**，即可隐藏控件，继续观看地图上方的实时标题。点击或轻点画面即可恢复控件。

## 快速上手

需要 [Node.js 18 或更高版本](https://nodejs.org/) 和 [Git](https://git-scm.com/)。PeekPal 支持 macOS。[Windows x64 预览版](docs/reference.md#windows-x64-preview) 尚未在 Windows 真机上测试。

**1. 在编程助手正在使用的项目文件夹中打开终端。** 运行以下命令。

```sh
npx github:yysun/peekpal
```

如果提示安装，按 **y** 确认。PeekPal 会按需下载并验证 Godot，然后打开 **Plane** 视图。无需配置 AI 模型。

**2. 让助手跑一次测试。** 窗口顶部会显示进度。如果没有动静，请确认 PeekPal 和助手打开的是同一个文件夹。从上一级文件夹启动，看不到子文件夹里的会话。

在右下角切换视图。按 **M** 静音，按 **Esc** 查看[设置和操作说明](docs/guide.md#settings)。关闭窗口即可停止观看。

## 在编程助手中使用

让 Codex Desktop 或 Claude Code 在你要查看的工作区运行同一条命令。

> 请在当前项目中运行 `npx github:yysun/peekpal`。

要把已打开的窗口切换到 Kart 视图，让助手运行 `npx github:yysun/peekpal kart`。[查看所有视图](docs/guide.md#switch-views)。

## 四种视图

| 视图 | 画面 | 失败 | Git 提交 |
| --- | --- | --- | --- |
| **Plane** | 多个任务同时进行时，飞机编队环绕小地球飞行。 | 雷雨云 | 热气球 |
| **Voyage** | 飞船在太空中飞行。每次调用工具，都会点亮一颗星。 | 红星 | 行星 |
| **Kart** | 赛车穿过公园。每次调用工具，都会撞碎玻璃方块。 | 红色方块 | 金色奖杯 |
| **Living Type** | 用文字显示进展。有更新的句子会散成光点，再在原处组成新句子。 | 红色文字 | 绿色文字 |

屏幕顶部显示哪个助手正在工作、正在做什么。

## 可选的本地 AI 解说

默认情况下，PeekPal 直接显示两个助手的进度消息和最终回答。想看摘要时，打开视图选择器旁的 **No Ollama** 菜单，选择已安装的本地模型。模型会总结本项目的 Codex 和 Claude Code 会话。PeekPal 会按项目记住你选择的模型。选择模型后，PeekPal 启动时会读取已保存的摘要，不会连接 Ollama。Plane 启动时会显示上次保存的标题和主题。发送消息后，它们会保留到下一次更新。只有助手的新进度消息或最终答复才会触发更新。你的消息仅用作上下文。

- **标题**概括刚刚发生的变化。
- 标题旁**最多显示四个标签**，列出你最近在做的事。这些主题可以跨多次更新保留，其中一些可能已经完成。
- **Living Type** 展开每个主题，列出有哪些变化、还有哪些问题待解决。

## 隐私与运行要求

在 Mac 上点击 [Pair iPhone](docs/iphone.md)，可通过可信 Wi-Fi 在手机上显示 Codex 和 Claude Code 的实时进度、摘要标题和最多四个主题、已开启的消息预览与工具标签、活动和 Git 统计。手机还会收到预估费用，以及你选定的城市或 Mac 所在时区的主要城市。Mac 不会发送设备定位信息。iPhone 应用没有上架 App Store，需要用 Xcode [自行构建并签名](docs/iphone.md#developer-setup)。共享默认关闭。配对后，重新打开该工作区会自动恢复共享，直到你手动停止。

PeekPal 读取所选工作区的本地会话，进度消息可能出现在屏幕上。Plane、Voyage 和 Living Type 还会显示[你所发消息的开头](docs/guide.md#your-messages-on-screen)，可以在设置中关闭。开启朗读后，周围的人可能听到项目内容。同一仓库中其他 Git 工作树的提交也会触发画面特效。

启用解说后，PeekPal 会将 Codex 和 Claude Code 会话中的用户请求、进度消息、答复、活动数据和上一版摘要发送给本机的 Ollama。首次生成摘要时还会附上 README 摘录。最新摘要保存在 `~/.peekpal/skills/` 下。

## 更多文档

[设置与操作](docs/guide.md) · [技术参考](docs/reference.md) · [开发指南](docs/guide.md#development) · [更新日志](CHANGELOG.md)

## 许可证

PeekPal 采用 [MIT 许可证](LICENSE)。[Kenney Car Kit](app/kart/kit/License.txt) 沿用其原有许可证。
