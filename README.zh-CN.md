# PeekPal

[English](README.md) · **简体中文**

**不用来回切换聊天窗口，也能知道 Codex Desktop 和 Claude Code 在忙什么。**

把 PeekPal 放在编辑器旁边或副屏上。每架飞机代表一个任务，飞行动作会随助手的操作实时变化。

[在浏览器中体验 Plane（示例数据）](https://yysun.github.io/peekpal/) · [快速上手](#快速上手) · [语音和摘要](#语音和摘要) · [用 iPhone 观看](#用-iphone-观看) · [用浏览器观看](#在-chatgpt-sites-上部署中继服务器)

![一架橙色飞机和两架蓝色飞机飞过地中海，旁边飘着一个热气球。](docs/plane.jpg)

*Plane 视图中的蓝色飞机代表 Codex，橙色飞机代表 Claude Code。每个热气球代表一次 Git 提交。*

## 快速上手

在想要查看的项目里，向本机的 Codex 或 Claude Code 发送这句话。

> 请使用 GitHub 仓库 yysun/peekpal 中的技能为我设置 PeekPal。

助手可以直接读取 [PeekPal 技能](skills/peekpal/SKILL.md)，检查运行环境并启动窗口，再询问你是否需要摘要、语音或远程观看。如果助手找不到技能，把 `https://github.com/yysun/peekpal/blob/main/skills/peekpal/SKILL.md` 发给它即可。

也可以在 macOS 或 [Windows x64（预览版）](docs/guide.md#windows-x64) 上进入同一项目文件夹，在终端运行[最新发布版](docs/guide.md#from-a-terminal)。

```sh
npx "github:yysun/peekpal#semver:*"
```

## 跟进多个项目

开始新任务时，PeekPal 会[自动切换到对应的项目](docs/guide.md#follow-projects)。点击左下角的**锁形图标**，就能锁定当前项目。

## 语音和摘要

打开 **Settings → Voice → Play on this Mac**，用普通话或英语[收听进展](docs/guide.md#spoken-headlines)。

**Qwen TTS** 可以在搭载 Apple 芯片的 Mac 上本地运行，需下载约 2 GB 的模型。把下面这段话发给 Codex 即可开始[配置 Qwen](docs/guide.md#qwen-tts)。

> 请在这台 Mac 上为 PeekPal 配置 Qwen TTS。按 GitHub 仓库 `yysun/peekpal` 中 `docs/guide.md` 的 Qwen TTS 一节操作，使用文中链接指定的模型版本，并验证安装结果。

重启 PeekPal，在 **Settings → Voice → Engine** 中选择 **Qwen**，再选一个普通话或英语音色试听。

**Ollama 摘要**可以让 PeekPal 先概括进展再朗读。把下面这段话发给 Codex 即可开始配置。

> 请帮我在这台 Mac 上设置 Ollama，让 PeekPal 生成摘要。优先使用已安装的模型。按 GitHub 仓库 `yysun/peekpal` 中的 `docs/guide.md` 操作。

在 [Settings → Headlines → Headline source](docs/guide.md#local-headlines) 中选择模型即可。

## 用 iPhone 观看

将 iPhone 连接到 Mac，请 Codex 帮你[安装应用](docs/iphone.md#developer-setup)。

> 请用 Xcode 构建 PeekPal 并安装到我的 iPhone 上。按 GitHub 仓库 `yysun/peekpal` 中 `docs/iphone.md` 的 Developer setup 一节操作。

让两台设备连上同一个 Wi-Fi，在 Mac 上点击 **Pair iPhone**，在 iPhone 上轻点 **Connect**。两个配对码完全一致时再[确认配对](docs/remote.zh-CN.md#通过-wi-fi-配对-iphone)。

## 在 ChatGPT Sites 上部署中继服务器

用 ChatGPT Sites 作为中继服务器，你就能通过互联网，在 iPhone 或浏览器上实时查看编程助手的工作进展。

1. **连接桌面应用。** 请 Codex 配置 Mac 上的 PeekPal，将助手的工作动态发送到中继服务器。窗口跟进的每个项目都会共享。只想共享一个项目时，请点击锁形图标。

   > 请从 GitHub 的 `yysun/peekpal` 安装或复用我的私有 PeekPal Site，自动连接这台 Mac。若还没有服务令牌，请创建一个。按 `web/relay/SITES.md` 操作。

   确认 **Settings → Relay** 显示 **Sites live**。观看期间，让 Mac 保持唤醒，别关闭 PeekPal。

2. **用浏览器观看。** 打开 Codex 提供的站点链接，用你的 ChatGPT 账号登录，即可实时查看桌面应用发来的动态。你也可以[从浏览器安装 Plane](docs/remote.zh-CN.md#从浏览器安装-plane)。

3. **离开当前 Wi-Fi 后用 iPhone 继续观看。** 设置完成后，让[已配对的 iPhone 通过 Wi-Fi 再连接一次 Mac](docs/remote.zh-CN.md#离开当前-wi-fi-后继续观看)。离开这个网络时，应用会自动切换到中继服务器。

## 使用指南

[设置与操作](docs/guide.md) · [技术参考](docs/reference.md) · [开发指南](docs/guide.md#development) · [更新日志](CHANGELOG.md)

## 许可证

PeekPal 采用 [MIT 许可证](LICENSE)。[Kenney Car Kit](app/kart/kit/License.txt) 沿用其原有许可证。
