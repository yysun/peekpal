# PeekPal

[English](README.md) · **简体中文**

**PeekPal 让你实时看到 Codex Desktop 和 Claude Code 在做什么**（支持 macOS 和 [Windows x64 预览版](docs/reference.md#windows-x64-preview)）。

在副屏上跟进编程助手的工作。你可以切换四种视图，回放错过的进展，也可以听本地模型用普通话或英语解说最新变化。[在浏览器中体验 Plane 演示](https://yysun.github.io/peekpal/)。

[快速上手](#快速上手) · [在编程助手中使用](#在编程助手中使用) · [远程观看](#远程观看) · [Ollama 摘要与 TTS 朗读](#ollama-摘要与-tts-朗读)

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

在 Plane 实时视图中，按 **I** 显示或隐藏飞行仪表。罗盘下方会实时显示当前飞机的经纬度。

## 远程观看

在想要关注的文件夹中打开 PeekPal。观看期间，请让 Mac 保持唤醒，并让 PeekPal 一直显示这个文件夹的动态。如果只想用浏览器观看，可以跳过配对，直接[设置私有中继](#用-chatgpt-sites-设置私有中继)。

### 通过 Wi-Fi 配对 iPhone

1. [用 Xcode 安装 iPhone 应用](docs/iphone.md#developer-setup)。将 iPhone 和 Mac 连接到同一个可信的 Wi-Fi 网络。
2. 在 Mac 上点击 **Pair iPhone**。横握 iPhone，打开 PeekPal，轻点 **Connect**。
3. 核对两台设备上的配对码。只有 12 个字符完全一致时，才轻点 **Codes match**。如果有任何不同，请在 Mac 上点击 **Cancel**，然后[重新配对](docs/iphone.md#first-flight)。

看到 **LIVE · Wi-Fi**，就说明 iPhone 已直连 Mac，正在实时显示 Plane 画面。如果只在这个网络下观看，设置到这里就完成了。

### 用 ChatGPT Sites 设置私有中继

有了中继，你就能通过蜂窝网络或其他 Wi-Fi 继续观看，也可以用浏览器观看。如果在设置中[找不到 Relay](docs/guide.md#if-relay-is-missing)，请先按指南操作。

在 Mac 上打开正在关注的文件夹，把下面这段话发给 Codex。

> 请从 GitHub 的 `yysun/peekpal` 安装或复用我的私有 PeekPal Site，自动连接这台 Mac 的当前工作区。若还没有服务令牌，请创建一个。按 `web/relay/SITES.md` 操作。

在 Mac 上打开 **Settings → Relay**，确认状态为 **Sites live**。现在就可以[在浏览器中观看](#在浏览器中观看)了。

**如果用 iPhone 应用观看**，请在设置完成后[通过 Wi-Fi 直连一次 Mac](docs/iphone.md#watch-away-from-wi-fi)。离开这个网络时，应用会自动切换到 **LIVE · Relay**，回来后自动切回 **LIVE · Wi-Fi**。

如需暂停远程共享，在 Mac 上选择 **Settings → Relay → Stop**。只有点击 **Start** 才会恢复共享。

### 在浏览器中观看

用支持 WebGL 2 的浏览器打开 Codex 在[设置中继](#用-chatgpt-sites-设置私有中继)时提供的私有链接，登录创建该站点的 ChatGPT 账号。收藏这个链接，下次就能直接打开。无需安装 iPhone 应用。

浏览器默认静音。轻点底部的扬声器图标，即可[开启音乐、音效或标题朗读](web/README.md#audio)。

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

启用摘要后，[本机 Ollama](docs/guide.md#local-headlines) 会收到会话片段、活动统计和上一次的摘要。PeekPal 不会为生成摘要而读取 README。[iPhone 共享](docs/guide.md#iphone)默认关闭。手机会在实时动态旁显示已配对的文件夹名称。窗口切换到未配对的文件夹时，手机会断开连接。切回已配对的文件夹后，手机会自动重连。

中继共享默认关闭。[活动、用量、标题和主题](web/README.md#privacy-and-authorization)可能透露项目隐私。浏览器收听时，中继还会收到标题朗读的短音频片段。**Stop** 会请求站点清除当前动态。**Forget** 还会移除 Mac 上这个工作区的凭据。**Forget address** 只会清除演示页记住的网址。

发布密钥保留在 Mac 上。iPhone 会将 Sites 服务令牌保存在 iOS 钥匙串中。该令牌可以读取整个站点。**如果手机丢失，请轮换 Sites 服务令牌。**

## 更多文档

[设置与操作](docs/guide.md) · [技术参考](docs/reference.md) · [开发指南](docs/guide.md#development) · [更新日志](CHANGELOG.md)

## 许可证

PeekPal 采用 [MIT 许可证](LICENSE)。[Kenney Car Kit](app/kart/kit/License.txt) 沿用其原有许可证。
