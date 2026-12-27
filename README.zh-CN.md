# PeekPal

[English](README.md) · **简体中文**

**不用来回切换聊天窗口，也能知道 Codex Desktop 和 Claude Code 在忙什么。**

把 PeekPal 放在副屏上，每架飞机代表一个任务。命令执行失败，飞机就会颠簸偏航。哪架飞机上方闪着金色的 **?**，就去对应的对话里看看助手在问什么。刚离开了一会儿？回来可以回放过去一小时的进展。

[在浏览器中体验 Plane（示例数据）](https://yysun.github.io/peekpal/) · [快速上手](#快速上手) · [桌面操作](#桌面操作) · [用 iPhone 或浏览器观看](#远程观看)

![一架橙色飞机和两架蓝色飞机飞过地中海，旁边飘着一个热气球。](docs/plane.jpg)

*Plane 视图中的蓝色飞机代表 Codex，橙色飞机代表 Claude Code。每个热气球代表一次 Git 提交。*

## 快速上手

请在 Mac 上安装 [Node.js 18 或更高版本](https://nodejs.org/) 和 [Git](https://git-scm.com/)，然后在本机打开一个 Codex Desktop 或 Claude Code 对话。[Windows x64 预览版](docs/reference.md#windows-x64-preview) 尚未在 Windows 真机上测试。

PeekPal 会查看不同项目的本地对话。你发的消息开头和助手的回复都可能出现在屏幕上。[共享屏幕前，先看看怎么隐藏消息](#隐私)。

### 在编程助手中使用

打开你想关注的项目，把下面这句话发给助手。

> 请在当前项目中运行 `npx "github:yysun/peekpal#semver:*"`。

你也可以在**助手正在使用的那个文件夹**里打开终端，运行同一条命令。

```sh
npx "github:yysun/peekpal#semver:*"
```

如果出现安装提示，请确认安装。PeekPal 会按需下载并验证 Godot，首次启动时打开 **Plane** 视图。

试着问助手一句“这个项目是做什么的？”飞机会晃动机翼，左上角会显示项目名和助手正在做的事。

## 四种视图

在窗口右下角[切换视图](docs/guide.md#switch-views)。

| 视图 | 画面 | 工作动态 | 工具执行失败 | Git 提交 |
| --- | --- | --- | --- | --- |
| **Plane** | 飞机编队环绕小地球飞行 | 机翼摆动，尾迹变橙 | 侧风把飞机吹偏 | 热气球 |
| **Voyage** | 飞船穿越太空 | 星星亮起 | 红星 | 行星 |
| **Kart** | 赛车穿过公园 | 玻璃方块碎裂 | 红色方块 | 金色奖杯 |
| **Living Type** | 文字消散，新句子在原处浮现 | 标题下方显示动态 | 红色文字 | 绿色文字 |

飞机上方闪着金色 **?** 时，回到对应的对话。[填写提问表单](docs/guide.md#questions-in-plane)或在这条对话里发一条消息，问号就会消失。

## 桌面操作

在另一个项目里开始新任务，PeekPal 就会切换过去，即使上一个任务还没结束。只想看当前项目？点击左下角的**锁形图标**。再点一次就能恢复[自动切换](docs/guide.md#follow-projects)。

| 想做什么 | 怎么操作 |
| --- | --- |
| [回放](docs/guide.md#replay)最近的工作 | **1** 看过去一小时，**2** 看过去一天，**3** 看过去一周 |
| 暂停或继续回放 | 按**空格键** |
| 回到实时画面 | 回放时按 **Esc** |
| 打开[设置](docs/guide.md#settings) | 实时观看时按 **Esc**，或点击右下角的齿轮 |
| 关闭或打开音乐和音效 | 按 **M** |
| 开启或关闭语音朗读 | 按 **V** |
| 显示或隐藏飞行仪表 | 在 Plane 实时视图中按 **I** |

关闭窗口即可停止观看。

## 远程观看

让 Mac 保持唤醒，并让 PeekPal 一直显示你要关注的文件夹。4.2.0 版支持 iPhone 通过 Wi-Fi 直连 Mac。**在浏览器里看实时进展，或在 iPhone 上用蜂窝网络观看，都需要 Mac 运行开发版。**

| 在哪里看 Plane | 需要什么 |
| --- | --- |
| [iPhone，与 Mac 连同一个 Wi-Fi](#通过-wi-fi-配对-iphone) | 用 Xcode 安装应用，配对一次 |
| [浏览器](#在浏览器中观看) | 支持 WebGL 2 的浏览器和[私有 ChatGPT 站点](#用-chatgpt-sites-设置私有中继)，无需安装 iPhone 应用 |
| [iPhone，使用蜂窝网络或其他 Wi-Fi](#用-chatgpt-sites-设置私有中继) | 已配对的应用和私有 ChatGPT 站点 |

### 通过 Wi-Fi 配对 iPhone

1. [用 Xcode 构建并安装应用](docs/iphone.md#developer-setup)。让两台设备连上同一个可信的 Wi-Fi 网络。
2. 在 Mac 上点击 **Pair iPhone**。横握 iPhone，打开 PeekPal，轻点 **Connect**。
3. 核对两边的配对码。12 个字符完全一致才轻点 **Codes match**。只要有一个不同，就在 Mac 上点击 **Cancel**，然后[重新配对](docs/iphone.md#first-flight)。

看到 **LIVE · Wi-Fi**，就说明 iPhone 已通过 Wi-Fi 直连 Mac。

### 在 iPhone 上驾驶

倾斜手机或用手指拖动就能转向。轻点飞机，让它表演特技。没有 Mac 也可以[离线飞行](docs/iphone.md#fly-offline)。

### 用 ChatGPT Sites 设置私有中继

中继会把 Mac 上的工作动态实时发送到你的私有站点。先[启动开发版](docs/guide.md#if-relay-is-missing)，然后在 Mac 上用 Codex 打开要共享的项目，发送下面这段话。

> 请从 GitHub 的 `yysun/peekpal` 安装或复用我的私有 PeekPal Site，自动连接这台 Mac 的当前工作区。若还没有服务令牌，请创建一个。按 `web/relay/SITES.md` 操作。

打开 **Settings → Relay**，确认状态为 **Sites live**。点击 **Stop** 就能暂停共享，直到你点击 **Start** 才会恢复。

如果用 iPhone 应用，请[再通过 Wi-Fi 直连一次 Mac](docs/iphone.md#watch-away-from-wi-fi)。离开这个网络后，应用会自动切换到 **LIVE · Relay**，回来后再切回 **LIVE · Wi-Fi**。

### 在浏览器中观看

[设置好中继](#用-chatgpt-sites-设置私有中继)后，打开 Codex 提供的链接，登录创建该站点的 ChatGPT 账号。浏览器默认静音。轻点扬声器图标即可[开启音乐、音效或朗读](web/README.md#audio)。

在想要打开的页面上，[将 Plane 安装到桌面或手机主屏幕](web/README.md#install-plane)。**PeekPal Demo** 会在稳定版发布后从 GitHub Pages 获取更新。**PeekPal Live** 则在站点所有者部署新版后从私有站点获取更新。完全关闭再打开应用即可加载新版。

## 语音朗读和 Ollama 摘要

PeekPal 默认直接显示助手的进展和回复。下面两项功能可以单独开启，也可以一起用。

- 按 **V** [收听最新进展](docs/guide.md#spoken-headlines)。用电脑自带的语音就能听普通话或英语，无需安装 Ollama。在 **Settings → Voice** 里选择音色、调整音量。
- 想[看摘要](docs/guide.md#local-headlines)，就在视图菜单旁选择本机已安装的 Ollama 模型。它会把每次更新概括成一句话，最多保留四个近期主题。在 Plane 里，有变化的主题会亮起。

## 隐私

- **共享屏幕前**，先锁定项目。同一 Git 仓库的关联工作树仍在锁定范围内。把 [Settings → Messages → Your messages](docs/guide.md#your-messages-on-screen) 设为 **Off** 可以隐藏你发的消息。助手的回复仍会显示。如果开了朗读，按 **V** 关闭。
- 开启 **Ollama 摘要**后，PeekPal 会把对话片段、活动统计和上一次的摘要发给本机模型。
- **iPhone 共享**默认关闭。手机会显示已配对的文件夹名和工作动态。切到未配对的文件夹时，手机会断开连接，切回来后自动重连。
- 开启[私有中继](web/README.md#privacy-and-authorization)后，站点会收到工作动态、用量、标题和主题。有人在浏览器里收听朗读时，站点还会收到语音片段。点击 **Stop** 会向站点请求清除当前动态。**Advanced → Forget** 还会从 Mac 移除这个工作区的凭据。

发布密钥留在 Mac 上。iPhone 把服务令牌保存在钥匙串里。该令牌可以读取整个站点。**如果手机丢失，请立即轮换 Sites 服务令牌。**

## 更多文档

[设置与操作](docs/guide.md) · [技术参考](docs/reference.md) · [开发指南](docs/guide.md#development) · [更新日志](CHANGELOG.md)

## 许可证

PeekPal 采用 [MIT 许可证](LICENSE)。[Kenney Car Kit](app/kart/kit/License.txt) 沿用其原有许可证。
