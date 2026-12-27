# PeekPal

[English](README.md) · **简体中文**

**PeekPal 让你实时看到 Codex Desktop 和 Claude Code 在做什么**（支持 macOS 和 [Windows x64 预览版](docs/reference.md#windows-x64-preview)）。

在副屏上跟进编程助手的工作。你可以切换四种视图，回放错过的进展，也可以听本地模型用普通话或英语解说最新变化。

**在 iPhone 上观看。** [将 iPhone 与 Mac 配对](docs/iphone.md)，即可通过 Wi-Fi 实时观看 Plane 画面，还能[亲自驾驶飞机](#在-iphone-上驾驶)。需要用 Xcode [自行构建应用](docs/iphone.md#developer-setup)。

[快速上手](#快速上手) · [在编程助手中使用](#在编程助手中使用) · [Ollama 摘要与 TTS 朗读](#ollama-摘要与-tts-朗读)

![一架橙色飞机和两架蓝色飞机经过一个热气球，飞向地中海，上方标题写着“Agents at work · 看得见”](docs/plane.jpg)

*Plane 视图，画面使用示例数据。橙色代表 Claude Code，蓝色代表 Codex，热气球代表一次 Git 提交。实时观看时，在桌面端点击或在 iPhone 上轻点代表提交的热气球，就能戳破它。*

## 快速上手

需要 [Node.js 18 或更高版本](https://nodejs.org/) 和 [Git](https://git-scm.com/)。PeekPal 支持 macOS。[Windows x64 预览版](docs/reference.md#windows-x64-preview) 尚未在 Windows 真机上测试。

**在编程助手正在使用的项目文件夹中打开终端。** 运行以下命令。

```sh
npx "github:yysun/peekpal#semver:*"
```

如果出现安装提示，请确认安装。PeekPal 会按需下载并验证 Godot，然后打开 **Plane** 视图。

一个窗口就能跟进所有项目。在 Codex Desktop 或 Claude Code 中开始新一轮对话时，窗口会自动切换到对应项目。左上角显示项目名，工作时在项目名后显示当前活动。点击左下角的锁形图标即可锁定当前项目。同一 Git 仓库的其他工作树仍属于该项目。再点一次恢复[自动切换](docs/guide.md#follow-projects)。

在右下角切换视图。关闭窗口即可停止观看。

## 在编程助手中使用

让 Codex Desktop 或 Claude Code 在你要查看的工作区运行同一条命令。

> 请在当前项目中运行 `npx "github:yysun/peekpal#semver:*"`。

要把已打开的窗口切换到 Kart 视图，让助手运行 `npx "github:yysun/peekpal#semver:*" kart`。[查看所有视图](docs/guide.md#switch-views)。

## 四种视图

| 视图 | 画面 | 事件 | 失败 | Git 提交 |
| --- | --- | --- | --- | --- |
| **Plane** | 多个任务同时进行时，飞机编队环绕小地球飞行。 | 机翼摆动、橙色尾迹 | 侧风吹得飞机颠簸偏航，随后飞机修正航向 | 热气球 |
| **Voyage** | 飞船在太空中飞行。 | 亮起的星星 | 红星 | 行星 |
| **Kart** | 赛车穿过公园。 | 碎裂的玻璃方块 | 红色方块 | 金色奖杯 |
| **Living Type** | 有更新的句子会散成光点，再在原处组成新句子。 | 标题下方的文字 | 红色文字 | 绿色文字 |

屏幕顶部显示哪个助手正在工作、正在做什么。在 Plane 视图中，助手打开[提问表单](docs/guide.md#questions-in-plane)时，对应的飞机上方会出现一个跳动的金色 **?**。填完表单或在同一对话中发送消息，问号就会消失。

## 在 iPhone 上驾驶

助手工作时，你可以亲自操控飞机。不连接 Mac 也能离线飞行。横握手机，保持平稳约一秒，当前角度就会成为平飞基准。屏幕顶部的薄荷绿色小机翼会跟着手机倾斜，恢复平飞时消失。

| 手势 | 效果 |
| --- | --- |
| 不触屏，直接倾斜手机 | 哪一侧低就向哪一侧转弯。前倾俯冲，后倾爬升。 |
| 左右拖动并按住 | 倾斜机翼并转弯 |
| 向上拖动并按住 | 俯冲并加速 |
| 向下拖动并按住 | 爬升并减速 |
| 双指拖动或捏合 | 环顾四周或缩放画面 |
| 轻点飞机 | 表演特技。如果这架飞机正在执行任务，它还会成为领航机。 |
| 轻点天空 | 重新校准平飞角度并显示按钮。再次轻点会重新校准，并隐藏按钮和飞行仪表。 |

拖动时，飞机优先跟随手指。松开手指后，飞机恢复平飞，并以手机当前的角度为新的平飞基准。

轻点三架飞机的图标开始飞行表演，轻点金色方块停止表演。其他按钮可以显示绿色飞行仪表、让飞机返航，以及打开设置。[查看 iPhone 的全部操作](docs/iphone.md#fly-offline)。

## Ollama 摘要与 TTS 朗读

PeekPal 默认直接显示助手的进度和回答。以下两项功能均可单独开启。

**[Ollama 摘要](docs/guide.md#local-headlines)** — 从模型选择器中选择本地模型。Ollama 会把助手的最新进展概括成一句标题。标题更新时，画面会保留最多四个近期主题。在 Plane 视图中，有变化的主题会亮起。

![Ollama 总结 PeekPal 的开发进展。标题为“语音设置现在更简单”，旁边列出离线地图、拍照模式、气球和语音设置四个主题，其中语音设置亮起。](docs/ollama-headline.png)

**[语音朗读（TTS）](docs/guide.md#spoken-headlines)** — 按 **V** 键，或在 **Settings → Headlines** 中开启 **Read aloud**，即可收听最新进展。音色和音量可在 **Settings → Voice** 中调整。

![标题设置中，可开启或关闭 Read aloud 朗读，上方显示 Ollama 模型和标题语言](docs/headlines-settings.png)

![语音设置中，已选中 Kokoro，可选择英语和普通话音色并调节音量](docs/voice-settings.png)

## 隐私

默认情况下，PeekPal 会检查各项目的本地会话，发现新一轮对话。共享屏幕前请锁定当前项目，以免显示其他项目的内容。[消息预览](docs/guide.md#your-messages-on-screen)、助手的回答和语音朗读都可能透露隐私。

启用摘要后，[本机 Ollama](docs/guide.md#local-headlines) 会收到会话片段、活动统计和上一次的摘要。PeekPal 不会为生成摘要而读取 README。[iPhone 共享](docs/guide.md#iphone)默认关闭。手机会在实时动态旁显示已配对的文件夹名称。重新打开该文件夹时会自动恢复共享。

[在浏览器中观看 Plane](web/README.md)。公开演示使用示例数据。选择 **Watch live** 打开自己的私有 HTTPS 中继，在那里完成浏览器配对。可以[用 Node.js 和 SQLite 自行部署](web/relay/README.md)，也可以使用私有 Sites 站点。Mac 仅在授权后才会共享。活动、当前标题和主题名称可能包含项目隐私信息。选择 **Settings → Stop Relay sharing** 或 **Stop Sites sharing** 即可断开。

在 Mac 的 **Settings → Relay** 中保存当前工作区的中继地址，发布凭据保存在 macOS 钥匙串。重启后打开 PeekPal 即可自动重连。[已配对的 iPhone](docs/iphone.md#watch-away-from-wi-fi) 通过 Wi-Fi 接收地址。离开本地网络时，私有 Sites 提供 **Open relay** 按钮，自托管中继则会在应用内自动连接。浏览器的 **Watch live** 只记住地址，选择 **Forget address** 即可清除。

## 更多文档

[设置与操作](docs/guide.md) · [技术参考](docs/reference.md) · [开发指南](docs/guide.md#development) · [更新日志](CHANGELOG.md)

## 许可证

PeekPal 采用 [MIT 许可证](LICENSE)。[Kenney Car Kit](app/kart/kit/License.txt) 沿用其原有许可证。
