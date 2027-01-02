# PeekPal

[English](README.md) · **简体中文**

**在一个窗口里实时查看 Codex 和 Claude Code 在各个项目中的进展。**

每架飞机代表一个任务。命令失败、助手等你回答或任务完成时，一眼就能看出来。

[在浏览器中体验 Plane（示例数据）](https://yysun.github.io/peekpal/)。

![一架橙色飞机和两架蓝色飞机飞过地中海，旁边飘着一个热气球。](docs/plane.jpg)

*蓝色飞机代表 Codex，橙色飞机代表 Claude Code。沿途的热气球代表 Git 提交。*

除了 Plane，桌面版还提供三种视图。

| Kart | Voyage | Living Type |
| --- | --- | --- |
| ![卡丁车在赛道上行驶](docs/kart.jpg) | ![飞船穿过星云](docs/voyage.jpg) | ![任务更新以大字和分栏文字呈现](docs/living-type.jpg) |

## 快速上手

支持 macOS 和 Windows 11 x64。Windows 10 x64 仍处于预览阶段。在 Windows 上，请使用本地文件夹，暂不支持 WSL。

### 使用 Codex 或 Claude Code 安装

打开项目，把下面这句话发给助手。

> 请使用 GitHub 仓库 yysun/peekpal 中的技能为我设置 PeekPal。

助手会检查运行环境，打开 PeekPal，并询问你是否要设置快捷方式、本地摘要和语音播报。需要远程观看时，也可以请它帮你设置。

### 从终端安装

安装 Node.js 22 或更高版本和 Git 后，在项目文件夹中运行以下命令。

```sh
npx "github:yysun/peekpal#semver:*"
```

首次启动可能需要下载 Godot（约 70 MB），耗时几分钟。看到 `PeekPal watching` 就表示启动成功。

PeekPal 首次启动时会自动创建快捷方式。macOS 上的位置是 `~/Applications/PeekPal.app`，Windows 上则在「开始」菜单中。下次可通过聚焦搜索或「开始」菜单打开 PeekPal。

## 查看任务进展

在 Plane 视图中，每个活跃对话都有一架对应的飞机。你可以同时关注不同项目中的对话，画面中最多有八架飞机。助手读取文件或运行命令时，飞机上方会出现 **read** 或 **command** 等标签。标题区会显示进展和助手的最终回复。

- **正在工作** — 飞机身后会留下实线尾迹。等待其他助手时，尾迹变成虚线。
- **等你回答** — 尾迹变黄，回到对应的对话即可回复。
- **遇到问题** — 命令执行失败时，飞机上方会闪现 **!!!**。如果任务因出错或达到用量上限而停止，尾迹会变红。
- **任务完成** — 尾迹消失，飞机继续巡航。

你可以回放最近一小时、一天或一周的动态，PeekPal 仍会实时跟踪新进展。音乐随工作节奏变化，空闲时音量自动降低。

## 控制共享范围

锁定项目后，窗口只显示当前项目及其关联 Git 工作树的动态。使用中继时，还要关闭其他 PeekPal 窗口，以免它们接管共享。

PeekPal 默认显示你的请求开头。你可以隐藏请求，但助手回复仍可能透露敏感信息。即使屏幕上只显示摘要，已配对的设备和中继也可能收到助手回复的原文片段。

## 语音和摘要

不同对话可以用不同音色播报，方便你听出是哪段对话有了进展。系统语音无需下载。如果你使用搭载 Apple 芯片的 Mac 或 Windows x64 电脑，可以请 Codex 设置 Qwen 语音播报。

> 请在这台电脑上为 PeekPal 配置 Qwen TTS。参照 GitHub 仓库 `yysun/peekpal` 中的 `docs/guide.md`，Windows 请看“Windows Qwen”，搭载 Apple 芯片的 Mac 请看“Qwen TTS”。请检查硬件，安装对应的指定模型版本并验证播放效果。

本地模型可以生成中文或英文摘要。你配置的服务会收到聊天片段。开启桌面语音且窗口未锁定时，其他活跃项目的动态也会发送给该服务。想用 Ollama 在本机生成摘要，请把下面这段话发给 Codex。

> 请在这台电脑上为 PeekPal 设置本地摘要。优先使用已安装的 Ollama 模型。按 GitHub 仓库 `yysun/peekpal` 中 `docs/guide.md` 的“Local headlines”一节操作。

[桌面版操作指南](docs/guide.md) · [语音选项](docs/guide.md#spoken-headlines) · [本地摘要](docs/guide.md#local-headlines)

## 用 iPhone 观看

通过 Wi-Fi 查看 Mac 或 Windows 电脑上的任务进展。[安装 iPhone 应用](docs/iphone.md#developer-setup)需要一台装有 Xcode 的 Mac。将 iPhone 连接到这台 Mac，请 Codex 安装 PeekPal。

> 请用 Xcode 构建 PeekPal 并安装到我的 iPhone 上。按 GitHub 仓库 `yysun/peekpal` 中 `docs/iphone.md` 的 Developer setup 一节操作。

后台播放和 Apple Watch 提醒默认开启。即使语音静音，锁屏、Apple Watch 或 CarPlay 仍可能显示含有私密信息的标题。

## 通过 ChatGPT Sites 远程观看

通过[私有 ChatGPT 站点](docs/remote.zh-CN.md#设置私有中继)，出门在外也能用浏览器或 iPhone 查看工作进展。

在 Mac 或 Windows 电脑上打开 PeekPal，关闭设置面板，然后把下面这段话发给同一台电脑上的 Codex。

> 请从 GitHub 仓库 `yysun/peekpal` 安装或复用我的私有 PeekPal Site，自动连接这台电脑。如需服务令牌，请创建一个。按 `web/relay/SITES.md` 操作。

确认 **Settings → Relay** 显示 **Sites live**。让电脑保持唤醒，并保持 PeekPal 运行。

- **浏览器** — 在浏览器中打开你的私有中继站点，即可在 Plane 视图中实时查看任务进展。
- **iPhone** — 设置完成后，让已配对的手机通过 Wi-Fi 再连接一次这台电脑。两台电脑共享一个站点时，即使只选中一台，手机也可能播放两台电脑的播报。

## 许可证

PeekPal 采用 [MIT 许可证](LICENSE)。[Kenney Car Kit](app/kart/kit/License.txt) 沿用其原有许可证。
