# PeekPal

[English](README.md) · **简体中文**

**不用来回切换聊天窗口，也能知道 Codex Desktop 和 Claude Code 在忙什么。**

PeekPal 用实时动画展示编程进展。每架飞机代表一个任务。命令执行失败，飞机就会偏航。助手[需要你回答问题](docs/guide.md#questions-in-plane)时，对应的飞机上方会闪出金色的 **?**。

把 PeekPal 放在编辑器旁边或副屏上。离开了一会儿？按 **1** 就能[回放过去一小时的进展](docs/guide.md#replay)。

[在浏览器中体验 Plane（示例数据）](https://yysun.github.io/peekpal/) · [快速上手](#快速上手) · [用 iPhone 或浏览器观看](#用-iphone-或浏览器观看)

![一架橙色飞机和两架蓝色飞机飞过地中海，旁边飘着一个热气球。](docs/plane.jpg)

*Plane 视图中的蓝色飞机代表 Codex，橙色飞机代表 Claude Code。每个热气球代表一次 Git 提交。*

## 快速上手

请在 Mac 上安装 [Node.js 18 或更高版本](https://nodejs.org/) 和 [Git](https://git-scm.com/)，然后在本机打开一个 Codex Desktop 或 Claude Code 对话。[Windows x64 预览版](docs/reference.md#windows-x64-preview) 尚未在 Windows 真机上测试。

PeekPal 会查看不同项目的本地对话。你发的消息开头和助手的回复都可能出现在屏幕上。[共享屏幕前，先看看怎么隐藏消息](#隐私)。

在**助手正在使用的项目文件夹**里打开终端，运行以下命令。

```sh
npx "github:yysun/peekpal#semver:*"
```

如果出现安装提示，请确认安装。PeekPal 会按需下载并验证 Godot，首次启动时打开 **Plane** 视图。

试着问助手一句“这个项目是做什么的？”飞机会晃动机翼，左上角会显示项目名和助手正在做的事。

在右下角的[视图菜单](docs/guide.md#switch-views)里，可以切换 **Plane**、**Voyage**、**Kart** 和 **Living Type**。关闭窗口即可停止观看。

## 用一个窗口跟进多个项目

PeekPal 会自动切到你刚启动新任务的项目。比如，Codex 正在跑 API 测试，你又让 Claude Code 修复另一个项目里的网页按钮。窗口会切到网站项目，API 测试照常运行。

只想看当前项目？点击左下角的**锁形图标**。再点一次就能[恢复自动切换](docs/guide.md#follow-projects)。

## 语音朗读和 Ollama 摘要

PeekPal 默认直接显示助手的进展和回复。下面两项功能可以单独开启，也可以一起用。

- [收听最新进展](docs/guide.md#spoken-headlines)。打开 **Settings → Voice → Play on this Mac**，用电脑自带的语音就能听普通话或英语，无需安装 Ollama。各设备独立控制播放。
- 想[看摘要](docs/guide.md#local-headlines)，就在 **Settings → Headlines → Headline source** 里选择本机已安装的 Ollama 模型。它会把每次更新概括成一句话，最多保留四个近期主题。选择 **Agent messages** 可恢复显示原文。在 Plane 里，有变化的主题会亮起。

## 用 iPhone 或浏览器观看

让 Mac 保持唤醒，并让 PeekPal 一直显示你要关注的文件夹。在同一个 Wi-Fi 下，iPhone 会直连 Mac。想用浏览器看实时进展，或换个网络继续看，请先把 Mac 连接到私有 ChatGPT 站点。

| 在哪里看 Plane | 需要什么 |
| --- | --- |
| [iPhone 和 Mac 连同一个 Wi-Fi](docs/remote.zh-CN.md#通过-wi-fi-配对-iphone) | 用 Xcode 构建并安装 iPhone 应用，再与 Mac 配对 |
| [浏览器](docs/remote.zh-CN.md#在浏览器中观看) | 支持 WebGL 2 的浏览器和私有 ChatGPT 站点，无需安装 iPhone 应用 |
| [iPhone 使用蜂窝网络或其他 Wi-Fi](docs/remote.zh-CN.md#离开当前-wi-fi-后继续观看) | 已配对的 iPhone 应用和私有 ChatGPT 站点 |

你也可以[从浏览器把 Plane 安装到电脑或手机上](docs/remote.zh-CN.md#从浏览器安装-plane)。

## 隐私

- **共享屏幕前**，先锁定项目。同一 Git 仓库的关联工作树仍在锁定范围内。把 [Settings → Messages → Your messages](docs/guide.md#your-messages-on-screen) 设为 **Off** 可以隐藏你发的消息。助手的回复仍会显示。要关闭本机朗读，请在 **Voice** 里关闭 **Play on this Mac**。其他设备需单独检查。
- 开启 **Ollama 摘要**后，PeekPal 会把对话片段、活动统计和上一次的摘要发给本机模型。
- **iPhone 共享**默认关闭。手机会显示已配对的文件夹名和工作动态。切到未配对的文件夹时，手机会断开连接，切回来后自动重连。
- 开启[私有中继](web/README.md#privacy-and-authorization)后，站点会收到工作动态、用量、标题和主题。有人在浏览器里收听朗读时，站点还会收到语音片段。你可以在 Mac 上[停止共享](docs/remote.zh-CN.md#停止共享)。如果用过中继的 iPhone 丢了，请立即[更换 Sites 服务令牌](docs/remote.zh-CN.md#手机丢失后怎么办)。

## 更多文档

[设置与操作](docs/guide.md) · [技术参考](docs/reference.md) · [开发指南](docs/guide.md#development) · [更新日志](CHANGELOG.md)

## 许可证

PeekPal 采用 [MIT 许可证](LICENSE)。[Kenney Car Kit](app/kart/kit/License.txt) 沿用其原有许可证。
