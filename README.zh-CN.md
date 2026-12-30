# PeekPal

[English](README.md) · **简体中文**

**不用来回切换聊天窗口，也能知道 Codex Desktop 和 Claude Code 在忙什么。**

把 PeekPal 放在编辑器旁边或副屏上。每架飞机代表一个任务，飞行动作会随助手的操作实时变化。

[在浏览器中体验 Plane（示例数据）](https://yysun.github.io/peekpal/)。首次打开需要联网。只有浏览器保留了缓存，才能离线重开。

![一架橙色飞机和两架蓝色飞机飞过地中海，旁边飘着一个热气球。](docs/plane.jpg)

*Plane 视图中的蓝色飞机代表 Codex，橙色飞机代表 Claude Code。每个热气球代表一次 Git 提交。*

## 快速上手

**已经在使用中继？** 从 6.0.0 起，即使无人观看，Mac 也会按现有设置发送过滤后的动态，其中可能包含屏幕上显示的助手回复。如需暂停上传，请在升级前选择 **Settings → Relay → Stop**。[先更新中继](docs/remote.zh-CN.md#升级中继)。

在想要查看的项目里，向本机的 Codex 或 Claude Code 发送这句话。

> 请使用 GitHub 仓库 yysun/peekpal 中的技能为我设置 PeekPal。

助手可以直接读取 PeekPal 技能，检查运行环境并启动窗口，再询问你是否需要摘要、语音或远程观看。如果助手找不到技能，把 `https://github.com/yysun/peekpal/blob/main/skills/peekpal/SKILL.md` 发给它即可。

**Codex Desktop 工具栏** · 设置时，助手会询问是否将 **PeekPal** 添加到当前项目的[本地环境](https://learn.chatgpt.com/docs/environments/local-environment)。同意后，助手会把这项操作保存到 `.codex/environments/` 目录下。下次在顶部工具栏选择 **PeekPal**，即可在独立窗口中启动最新发布版。如果窗口已打开，PeekPal 会沿用该窗口。

如果打开的是 PeekPal 仓库本身，工具栏中的 **PeekPal**、**PeekPal Voyage** 和 **PeekPal Kart** 都会运行本地检出的代码。

也可以在 macOS 或 [Windows x64（预览版）](docs/guide.md#windows-x64) 上安装 Node.js 18 或更高版本和 Git，进入项目文件夹，在终端任选一条命令运行。

**最新发布版（推荐）** [`#semver:*`](docs/guide.md#from-a-terminal) 会自动选择版本，无需手动填写版本号。

```sh
npx "github:yysun/peekpal#semver:*"
```

**开发版** 运行 `main` 分支的最新代码，包含尚未发布的改动。

```sh
npx "github:yysun/peekpal"
```

PeekPal 将设置、故事和配对信息保存在当前系统用户的 [`~/.peekpal`](docs/guide.md#storage) 目录中。所有项目共用一套设置。

## 跟进多个项目

开始新任务时，PeekPal 会自动切换到对应的项目。点击左下角的**锁形图标**，就能让当前窗口停留在这个项目。**锁定范围包括所有关联的 Git 工作树。** 其中任何一个工作树的聊天消息都可能出现在桌面、已配对的 iPhone 和已连接的浏览器上。

如果只想通过中继共享这个项目，请关闭其他 PeekPal 窗口。当前窗口连续 15 秒没有更新时，即使它仍处于锁定状态，其他已获授权的窗口也可能接管中继，开始共享自己的项目。

## 飞行操作与翼尖尾迹

在 Plane 视图中，与机身同色的实线表示正在工作，虚线表示正在等待其他助手。黄色表示有问题等你回答。出错或达到用量上限时，尾迹会变红五秒。

按 **Q** 开始飞行表演，按 **H** 飞回家。七种音乐风格随机轮播，点击 **LIVE** 旁的风格或曲名就能切换到下一种。

在 Mac 和私有实时网页版中，所有任务结束两分钟后，音乐会渐弱到平时音量的 50%，五分钟后降到 5%。Codex 或 Claude Code 开始工作时，音乐会恢复到平时的音量。每次渐变持续五秒。手动开启飞行表演时，音乐按正常音量播放。

## 语音和摘要

打开 **Settings → Voice → Play on this Mac**，用普通话或英语收听进展。

**Qwen TTS** 可在搭载 Apple 芯片的 Mac 和 [Windows 预览版](docs/guide.md#windows-qwen)上本地运行。Windows 安装了 Qwen 1.7B 后会优先使用 NVIDIA CUDA 运行该模型。原有的 0.6B 模型仍可通过 CUDA 或 OpenVINO 运行。重命名一个文件夹即可[切换模型](docs/guide.md#windows-qwen)。Mac 版需下载约 2 GB 的模型。把下面这段话发给 Codex 即可在 Mac 上配置 Qwen。

> 请在这台 Mac 上为 PeekPal 配置 Qwen TTS。按 GitHub 仓库 `yysun/peekpal` 中 `docs/guide.md` 的 Qwen TTS 一节操作，使用文中链接指定的模型版本，并验证安装结果。

重启 PeekPal，在 **Settings → Voice → Engine** 中选择 **Qwen**，再选一个普通话或英语音色试听。

**本地摘要**可以让 PeekPal 先概括进展再朗读。打开 **Settings → Headlines**，兼容 OpenAI API 的本地服务默认为 Ollama。使用 Magnitude 时，把端口从 `11434` 改成 `10100`，点击 **Apply and check**。这两个服务在本机使用时都可以留空 API key。

在 **Headline source** 中选择模型后，PeekPal 会把当前窗口跟随的所有项目的聊天片段发送给该服务。[回放](docs/guide.md#replay)时，每播到一条经过过滤的助手消息，PeekPal 就用同一个模型生成标题。选择 **Agent messages** 即可停止实时和回放模式下的模型请求。[服务设置与隐私](docs/guide.md#local-headlines)

需要设置 Ollama 时，可以把下面这段话发给 Codex。

> 请帮我在这台 Mac 上设置 Ollama，让 PeekPal 生成摘要。优先使用已安装的模型。按 GitHub 仓库 `yysun/peekpal` 中的 `docs/guide.md` 操作。

## 用 iPhone 观看

iPhone 应用需要单独更新。将 iPhone 连接到 Mac，请 Codex 帮你构建并安装应用。

> 请用 Xcode 构建 PeekPal 并安装到我的 iPhone 上。按 GitHub 仓库 `yysun/peekpal` 中 `docs/iphone.md` 的 Developer setup 一节操作。

让两台设备连上同一个 Wi-Fi，在 Mac 上点击 **Pair iPhone**，在 iPhone 上轻点 **Connect**。两个配对码完全一致时再确认配对。

要在 iPhone 上收听实时标题，请在 Mac 上选择 **Kokoro** 或 **Qwen**，并将手机上的 **Voice** 调到零以上。使用中继时，短语音片段会经过你的私有中继服务器。

**后台播放默认开启。** 保持实时连接且 **Music** 大于零时，切换应用或锁屏后，音乐和语音播报会继续播放。使用中继可能消耗移动数据。即使将 **Voice** 调到零，锁屏仍可能显示含有私密信息的标题。轻点天空，再轻点齿轮旁的锁形按钮，即可关闭[后台播放](docs/remote.zh-CN.md)。锁屏上的 **Stop** 只结束本次播放。

最后一个 Codex 或 Claude Code 任务结束两分钟后，音乐会渐弱到 **Music** 设定音量的 50%，五分钟后降到 5%。有新任务时，音乐会恢复到设定音量。每次渐变持续五秒，锁屏时同样生效。**Voice** 音量保持不变。

连接中断时，手机会继续播放本地音乐，最多重试五分钟。PeekPal 可能通过移动数据切换到你已授权的中继。恢复连接后只播报新标题，跳过断线期间的内容。

来电时，音乐和语音会暂停。通话结束后，如果 iOS 允许，PeekPal 会从暂停处继续播放音乐，自动重连并播报新标题。通话期间错过的内容不会补播。轻点 **Stop** 或断开耳机会取消自动恢复。

## 在 ChatGPT Sites 上部署中继服务器

用 ChatGPT Sites 作为中继服务器，你就能通过互联网，在 iPhone 或浏览器上实时查看编程助手的工作进展。

1. **连接桌面应用。** 请 Codex 配置 Mac 上的 PeekPal，将助手的工作动态发送到中继服务器。窗口跟进的每个项目都会共享。

   > 请从 GitHub 的 `yysun/peekpal` 安装或复用我的私有 PeekPal Site，自动连接这台 Mac。若还没有服务令牌，请创建一个。按 `web/relay/SITES.md` 操作。

   确认 **Settings → Relay** 显示 **Sites live**。观看期间，让 Mac 保持唤醒，别关闭 PeekPal。想节省 GPU，可以将窗口最小化。

2. **用浏览器观看。** 打开 Codex 提供的站点链接，用你的 ChatGPT 账号登录，即可实时查看桌面应用发来的动态。轻点扬声器，分别调节音乐、语音和音效。浏览器会为这个站点记住各项音量。将滑块调到 0% 即可静音，轻点图标可恢复上次的音量。关闭 **Voice** 会停止语音请求。你也可以[从浏览器安装 Plane](docs/remote.zh-CN.md#从浏览器安装-plane)。

3. **离开当前 Wi-Fi 后用 iPhone 继续观看。** 设置完成后，让已配对的 iPhone 通过 Wi-Fi 再连接一次 Mac。离开这个网络时，应用会自动切换到中继服务器。

即使关闭 **Voice**，通过中继观看也需要网络支持 WebSocket。手机和网页各自通过一个安全连接接收动态，开启收听后还会通过同一连接接收语音。Mac 不再定时上传。十秒没有新动态时，**Waiting for updates** 会取代上一个标题，音乐继续播放。关闭观看页面后，共享仍会继续。要停止上传，请在 Mac 上选择 **Settings → Relay → Stop**。

## 使用指南

[设置与操作](docs/guide.md) · [iPhone 与浏览器观看](docs/remote.zh-CN.md) · [技术参考](docs/reference.md) · [更新日志](CHANGELOG.md)

## 许可证

PeekPal 采用 [MIT 许可证](LICENSE)。[Kenney Car Kit](app/kart/kit/License.txt) 沿用其原有许可证。
