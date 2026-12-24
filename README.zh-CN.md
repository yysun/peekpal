# PeekPal

[English](README.md) · **简体中文**

**PeekPal 是一款智能体技能，让你实时看到 Codex Desktop 和 Claude Code 在做什么**（支持 macOS 和 [Windows x64 预览版](docs/reference.md#windows-x64-preview)）。

瞥一眼副屏，就知道编程助手在忙什么、改了什么、任务做完了没有。你可以在四种 Godot 视图之间切换，回放错过的进展，也可以让本地模型解释这次改动。

[快速上手](#快速上手) · [可选的本地 AI 解说](#可选的本地-ai-解说)

![一架橙色飞机和两架蓝色飞机飞过澳大利亚上空的热气球，上方标题写着“Agents at work · 看得见”](docs/plane.jpg)

*Plane 视图，画面使用示例数据。橙色代表 Claude Code，蓝色代表 Codex，热气球代表一次 Git 提交。*

## 快速上手

**1. 安装。** 在 Mac 或 Windows x64 上，将下面这段话粘贴到 Codex Desktop 或 Claude Code：

```text
安装 PeekPal 技能：https://github.com/yysun/peekpal/tree/main/skills/peekpal
```

**2. 查看项目。** 用编程助手打开项目。在 Codex 中输入 `用 $peekpal 查看当前项目的进展`，在 Claude Code 中输入 `/peekpal`。如果找不到技能，请重启编程助手。

**3. 让助手做个任务，** 例如运行一项测试。PeekPal 默认打开 **Plane** 视图，你可以在右下角切换。

**4. 回放错过的进展。** 按 **1**、**2** 或 **3**，分别回放最近一小时、一天或一周的活动。按**空格键**暂停或继续，按 **Esc** 返回实时画面。

关闭窗口即可停止查看。

首次启动时，如果本机没有 Godot 4.8，PeekPal 会自动下载并验证。运行技能需要 [Node.js](https://nodejs.org/) 18 或更高版本。如需 AI 解说，请安装本地聊天模型并启动 [Ollama](https://ollama.com/)。也可以选择[其他安装方式](docs/skill.md#install)。

**想直接用终端？** 先安装 Git，再在项目文件夹中运行下面的命令。无需安装技能，打开的是同一个窗口。

```sh
npx github:yysun/peekpal
```

在命令后加上 `plane`、`voyage`、`kart` 或 `live-type` 可以指定视图。参见[终端命令说明](docs/skill.md#from-a-terminal)。

**Windows x64 目前是预览版，** 还没有在 Windows 电脑上实际测试过，可能无法启动或部分功能异常。请先查看[运行要求和已知限制](docs/reference.md#windows-x64-preview)。

## 四种视图

| 视图 | 画面 | 失败 | Git 提交 |
| --- | --- | --- | --- |
| **Plane** | 多个任务同时进行时，飞机编队环绕小地球飞行。 | 雷雨云 | 热气球 |
| **Voyage** | 飞船在太空中飞行。每次调用工具，都会点亮一颗星。 | 红星 | 行星 |
| **Kart** | 赛车穿过公园。每次调用工具，都会撞碎玻璃方块。 | 红色方块 | 金色奖杯 |
| **Living Type** | 用文字显示进展。有更新的句子会散成光点，再在原处组成新句子。 | 红色文字 | 绿色文字 |

屏幕顶部显示哪个助手正在工作、正在做什么。

## 可选的本地 AI 解说

默认情况下，PeekPal 直接显示两个助手的进度消息。想看摘要时，打开视图选择器旁的 **No Ollama** 菜单，选择已安装的本地模型。模型会总结本项目的 Codex 和 Claude Code 会话。PeekPal 会按项目记住你选择的模型。

- **标题**概括刚刚发生的变化。
- 标题旁**最多显示四个标签**，列出你最近在做的事。这些主题可以跨多次更新保留，其中一些可能已经完成。
- **Living Type** 展开每个主题，列出有哪些变化、还有哪些问题待解决。

## 隐私与运行要求

PeekPal 读取所选工作区的本地会话，进度消息可能出现在屏幕上。Living Type 还会显示[你所发消息的开头](docs/skill.md#your-messages-on-screen)，可以关闭。同一仓库中其他 Git 工作树的提交也会触发画面特效。

启用解说后，PeekPal 会将 Codex 和 Claude Code 会话中的用户请求、进度消息、答复、活动数据和上一版摘要发送给本机的 Ollama。首次生成摘要时还会附上 README 摘录。最新摘要保存在 `~/.peekpal/skills/` 下。

## 更多文档

[技能安装与操作](docs/skill.md) · [技术参考](docs/reference.md) · [技能开发](docs/skill.md#development) · [更新日志](CHANGELOG.md)

## 许可证

PeekPal 采用 [MIT 许可证](LICENSE)。[Kenney Car Kit](skills/peekpal/kart/kit/License.txt) 沿用其原有许可证。
