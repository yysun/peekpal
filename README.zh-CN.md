# PeekPal

[English](README.md) · **简体中文**

**不用来回切换聊天窗口，也能知道 Codex 和 Claude Code 在忙什么。**

把 PeekPal 放在编辑器旁边或副屏上。每架飞机代表一个任务，飞行动作会随助手的操作实时变化。

[在浏览器中体验 Plane（示例数据）](https://yysun.github.io/peekpal/)。

![一架橙色飞机和两架蓝色飞机飞过地中海，旁边飘着一个热气球。](docs/plane.jpg)

*蓝色飞机代表 Codex，橙色飞机代表 Claude Code。沿途的热气球代表 Git 提交。*

在桌面版右下角的菜单中，可以随时从 Plane 切换到其他视图。

| Kart | Voyage | Living Type |
| --- | --- | --- |
| ![卡丁车在赛道上行驶](docs/kart.jpg) | ![飞船穿过星云](docs/voyage.jpg) | ![任务更新以大字和分栏文字呈现](docs/living-type.jpg) |

## 快速上手

支持 macOS 和 Windows 11 x64。Windows 10 x64 仍处于预览阶段。在 Windows 上，请使用本地文件夹，暂不支持 WSL。

**已经在使用中继？** 请[先更新中继](docs/remote.zh-CN.md#升级中继)。即使无人观看，电脑也会上传过滤后的动态，包括助手回复，默认还会上传你的请求开头。如需暂停上传，请在升级前选择 **Settings → Relay → Stop**。

**使用 Codex 桌面版或 Claude Code。** 打开项目，把下面这句话发给助手，安装最新发布版。

> 请使用 GitHub 仓库 yysun/peekpal 中的技能为我设置 PeekPal。

助手会检查运行环境，打开 PeekPal，再询问你是否要添加适合当前客户端的快捷方式。它也可以帮你设置摘要、语音和远程观看。

**从终端启动。** 安装 Node.js 22 或更高版本和 Git。在项目文件夹中选择下面一条命令运行，看到下载提示时确认即可。

**Codex 桌面版或 Claude Code** — 最新发布版

```sh
npx "github:yysun/peekpal#semver:*"
```

**Codex CLI 交互式会话** — 开发版。请先关闭该项目已打开的 PeekPal 窗口。开发版支持同时记录账号 ID 和用户 ID 的交互式会话，跳过 `codex exec` 任务。

```sh
npx github:yysun/peekpal
```

首次启动时，如果没有可复用的 Godot，PeekPal 会下载约 70 MB 的运行文件。下载和初始化可能需要几分钟。看到 `PeekPal watching` 就表示启动成功。

开发版首次启动时会自动创建快捷方式。macOS 上的位置是 `~/Applications/PeekPal.app`，Windows 上则在「开始」菜单中。下次可通过聚焦搜索或「开始」菜单打开 PeekPal。

在 **Settings → Shortcuts** 中，选择 **Codex toolbar** 为当前项目添加工具栏按钮，选择 **Claude Code** 添加个人命令 `/peekpal`，或选择 **Desktop** 从桌面启动并自动跟随不同项目的新任务。通过设置技能或这三种快捷方式启动的都是最新发布版。在正式发布 CLI 支持之前，每次用 PeekPal 查看 Codex CLI 会话时，请用上面的开发版命令启动。

## 查看任务进展

与机身同色的实线尾迹表示助手正在工作，虚线表示正在等待其他助手。**黄色表示有问题等你回答。** 命令执行失败时，飞机上方会出现警告，飞机会遇到侧风。如果任务因错误或达到用量上限而停止，尾迹会变红 5 秒。

每轮任务成功结束后，如果有文件尚未提交，PeekPal 会提醒你。开发版还会在这条提醒中显示尚未合并到 `main` 的本地分支数（如有）。同一工作树在 15 分钟内不会重复提醒。出现新提交或检测到工作树没有未提交的更改时，计时会重置。

按 **Q** 开始飞行表演，按 **H** 飞回家。点击 **LIVE** 旁的风格或曲名切换音乐。音乐会随任务状态变化。

在 Mac 和 Windows 上，空闲两分钟后，音乐音量会逐渐降到设定值的 50%，空闲五分钟后降到设定值的 5%。有新任务时，音量会恢复到设定值。每次音量变化持续 5 秒，语音和音效不受影响。下个版本发布前，Windows 用户需使用开发版才能体验此功能。


## 控制共享范围

未锁定时，窗口会同时显示不同项目中的活跃对话。活跃对话来自不同名称的仓库时，每架飞机下方会在事件提示的间隙显示仓库名。当前标题所属的仓库名会显示为金色。此时，桌面端的每条标题都以仓库名开头。语音不会朗读这个标签。新任务会选中对应的项目，消息、回放和共享也会随之切换。点击左下角的**锁形图标**，只显示当前项目及其所有关联 Git 工作树中的对话。如果只想通过中继共享这个项目，请关闭其他 PeekPal 窗口。当前窗口连续 15 秒没有更新时，其他已获授权的窗口可能接管中继。

如果不想显示或朗读自己的请求，请选择 **Settings → Messages → Your messages → Off**。桌面和已连接的设备仍会显示助手的动态标题，其中可能包含敏感信息。

PeekPal 将设置、故事和配对信息保存在当前系统用户的 `~/.peekpal` 目录中。所有项目共用一套设置。

## 语音和摘要

在 **Settings → Voice** 中打开 **Play on this PC** 或 **Play on this Mac**，依次收听各个活跃项目中 Codex 和 Claude Code 的进展。锁定窗口后，只有当前项目及其关联工作树的消息会被朗读或发给标题模型。手机和浏览器仍只跟随当前项目。使用 System、Kokoro 或 Qwen 实时播报时，PeekPal 会为新对话分配尚未用过的音色，方便你凭声音区分对话。所有音色都用过后，优先复用空闲音色。使用 Qwen 时，同一对话的中英文播报共用一个音色。

想听上海话，先[在本机安装 CosyVoice Wu](docs/guide.md#cosyvoice-wu)，再选 **Engine → CosyVoice Wu** 和 **Chinese dialect → Shanghainese (上海话)**。所有对话共用一种方言。中文标题用上海话朗读，英文仍用英语朗读。选用摘要模型后，PeekPal 也会请模型用上海话写中文标题和 Echo 复述。

**本地语音。** [Kokoro](docs/guide.md#kokoro) 可在 Windows 和 Mac 上使用 CPU 运行。Qwen TTS 支持搭载 Apple 芯片的 Mac（模型约 2 GB），在 [Windows 上仍为预览功能](docs/guide.md#windows-qwen)。把下面这段话发给 Codex 即可安装。

> 请在这台电脑上为 PeekPal 配置 Qwen TTS。参照 GitHub 仓库 `yysun/peekpal` 中的 `docs/guide.md`，Windows 请看“Windows Qwen”，搭载 Apple 芯片的 Mac 请看“Qwen TTS”。请检查硬件，安装对应的指定模型版本并验证播放效果。

重启 PeekPal，在 **Settings → Voice → Engine** 中选择 **Qwen**，再选一个音色试听。

**精简播报。** 想在本机先生成摘要再朗读，可以请 Codex 设置 Ollama。

> 请在这台电脑上为 PeekPal 设置本地摘要。优先使用已安装的 Ollama 模型。按 GitHub 仓库 `yysun/peekpal` 中 `docs/guide.md` 的“Local headlines”一节操作。

在 **Settings → Headlines → Headline source** 中选择模型。PeekPal 会把当前项目的聊天片段发送给你配置的服务。开启本机语音且窗口未锁定时，其他活跃项目中经过过滤的助手消息也会逐条发给该服务。回放时，每播到一条经过过滤的助手消息，PeekPal 就用同一个模型生成标题。选择 **Agent messages** 即可停止实时和回放模式下的模型请求。

在 **Settings → Messages → Your messages** 中，**On** 会显示并朗读你请求的开头，**Echo** 会显示并朗读所选模型生成的简短复述。**Settings → Messages → Language** 同时控制你的复述和助手标题的语言。选择 **Automatic** 会跟随你的消息语言。读完后才会显示助手的回复。选择 **Off** 则两者都关闭。连接的 iPhone 和网页端也会收到这些标题。使用 Qwen、Kokoro 或 CosyVoice Wu 可以共享语音。

在桌面端、iPhone 或网页版的 Plane 实时画面中，点一下生成的标题或话题即可查看纯文本格式的助手原文（最多 300 个字符），再点一次即可切回标题。已配对的设备和中继服务会随标题一起收到过滤后的原文。

## 用 iPhone 观看

iPhone 应用需要单独更新。将 iPhone 连接到 Mac，请 Codex 安装应用。

> 请用 Xcode 构建 PeekPal 并安装到我的 iPhone 上。按 GitHub 仓库 `yysun/peekpal` 中 `docs/iphone.md` 的 Developer setup 一节操作。

让两台设备连上同一个可信的 Wi-Fi，在 Windows 电脑或 Mac 上点击 **Pair iPhone**，在 iPhone 上轻点 **Connect**，选择与电脑上显示的编号相符的设备。两个配对码完全一致时再确认。要收听进展，请选择 Qwen、Kokoro 或 CosyVoice Wu，并将手机上的 **Voice** 调到零以上。

点 **Settings → Computer → Pair another** 添加电脑。把两台电脑各自的 **Relay only** 都关掉，再选 **Automatic**，就能通过 Wi-Fi 同时接收两台电脑的标题和语音。**Wi-Fi · 2** 表示两台都已连接。在 **Connection** 下可查看各自的连接状态，点 **Disconnect** 可暂停两台。通过 Wi-Fi 直连时，如只想看一台，在 **Computer** 下选中它。

**后台播放默认开启。** 其他应用播放音频时，PeekPal 会自动静音音乐和音效，媒体控制仍由其他应用使用。开启 **Voice** 即可收听语音播报。将 **Music** 调到零，其他应用停止播放后，音乐也会保持静音。PeekPal 播放音乐时，在锁屏或控制中心轻点「上一首」或「下一首」即可切换曲风。即使将 **Voice** 调到零，锁屏仍可能显示含有私密信息的标题。轻点天空，打开**设置 → Background playback** 即可关闭后台播放。**Stop** 只结束本次播放。

**手表提醒默认开启。** 允许通知，保持后台播放并锁定 iPhone。每条新标题、提问和成功完成的任务都可触发手表提醒。过滤后的标题可能保留在通知中心，使用 iOS 18 和 watchOS 11 或更高版本时也可能显示在智能叠放中。关闭**设置 → Watch alerts** 即可停止通知和实时活动。

**CarPlay。** PeekPal 在后台播放音乐时，打开 CarPlay 的「正在播放」，或查看仪表盘上的媒体卡片。最新标题会显示在 PeekPal 名称下方，随工作进展自动更新。即使将 **Voice** 调到零，乘客仍可能看到含有私密信息的标题。

*已连接 iPhone 在 CarPlay 模拟器中测试，尚未在实车上测试。*

## 通过 ChatGPT Sites 远程观看

设置私有站点后，你就能用浏览器或 iPhone 在外面查看进展。即使无人观看，Windows 电脑或 Mac 也会上传过滤后的动态，范围包括当前窗口跟随的所有项目。远程收听时，语音片段也会经过中继。

> 请从 GitHub 的 `yysun/peekpal` 安装或复用我的私有 PeekPal Site，自动连接这台电脑。若还没有服务令牌，请创建一个。按 `web/relay/SITES.md` 操作。

确认 **Settings → Relay** 显示 **Sites live**。让电脑保持唤醒，并保持 PeekPal 运行。Mac 和 Windows 电脑可以使用各自的发布密钥共享一个站点。先更新站点和数据库，再更新 iPhone 应用。通过共享站点收听时，即使只选中一台电脑，手机也可能收到两台电脑的播报。**Relay · 2** 表示两台电脑最近都发来了动态。浏览器每次显示一台电脑的内容。

- **浏览器** — 打开 Codex 提供的链接，用你的 ChatGPT 账号登录。轻点扬声器，分别调节音乐、语音和音效。
- **iPhone** — 设置完成后，让已配对的手机通过 Wi-Fi 再连接一次电脑。没有 Wi-Fi 时，PeekPal 会立即尝试连接所选电脑的中继，可能消耗移动数据。

**关闭观看页面后，共享仍会继续。** 要停止上传，请在电脑上选择 **Settings → Relay → Stop**。

## 使用指南

[设置与操作](docs/guide.md) · [iPhone 与浏览器观看](docs/remote.zh-CN.md)

## 许可证

PeekPal 采用 [MIT 许可证](LICENSE)。[Kenney Car Kit](app/kart/kit/License.txt) 沿用其原有许可证。
