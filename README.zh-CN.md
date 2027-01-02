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

### 从终端安装

安装 Node.js 22 或更高版本和 Git 后，在项目文件夹中运行以下命令。

```sh
npx "github:yysun/peekpal#semver:*"
```

首次启动可能需要下载 Godot（约 70 MB），耗时几分钟。看到 `PeekPal watching` 就表示启动成功。

开发版首次启动时会自动创建快捷方式。macOS 上的位置是 `~/Applications/PeekPal.app`，Windows 上则在「开始」菜单中。下次可通过聚焦搜索或「开始」菜单打开 PeekPal。

## 查看任务进展

同时关注多个项目的对话。在 Plane 中，黄色尾迹表示**助手有问题等你回答**。命令执行失败时，飞机上方会闪现 **!!!**。红色尾迹表示任务因出错或达到用量上限而停止。

你可以回放最近一小时、一天或一周的动态，PeekPal 仍会实时跟踪新进展。音乐随工作节奏变化，空闲时音量自动降低。Windows 目前需要使用开发版才能自动降低音量。

## 控制共享范围

锁定项目后，窗口只显示当前项目及其关联 Git 工作树的动态。使用中继时，还要关闭其他 PeekPal 窗口，以免它们接管共享。

PeekPal 默认显示你的请求开头。你可以隐藏请求，但助手回复仍可能透露敏感信息。即使屏幕上只显示摘要，已配对的设备和中继也可能收到助手回复的原文片段。

## 语音和摘要

不同对话可以用不同音色播报，方便你听出是哪段对话有了进展。系统语音无需下载。

本地模型可以生成中文或英文摘要。你配置的服务会收到聊天片段。开启桌面语音且窗口未锁定时，其他活跃项目的动态也会发送给该服务。

[桌面版操作指南](docs/guide.md) · [语音选项](docs/guide.md#spoken-headlines) · [本地摘要](docs/guide.md#local-headlines)

## 用 iPhone 观看

通过 Wi-Fi 查看 Mac 或 Windows 电脑上的任务进展。[安装 iPhone 应用](docs/iphone.md#developer-setup)需要一台装有 Xcode 的 Mac。

后台播放和 Apple Watch 提醒默认开启。即使语音静音，锁屏、Apple Watch 或 CarPlay 仍可能显示含有私密信息的标题。

## 远程观看

通过[私有 ChatGPT 站点](docs/remote.zh-CN.md#设置私有中继)，出门在外也能用浏览器或 iPhone 查看进展。两台电脑共享一个站点时，手机可以播放两台电脑的播报。

**关闭浏览器后，共享仍会继续。** 即使无人观看，中继也会收到当前窗口所跟随的所有项目的动态。内容经过过滤，包括助手回复，默认还包括你的请求开头。远程收听时，语音片段也会经过中继。要停止上传，请在电脑上选择 **Settings → Relay → Stop**。

## 许可证

PeekPal 采用 [MIT 许可证](LICENSE)。[Kenney Car Kit](app/kart/kit/License.txt) 沿用其原有许可证。
