# 用 iPhone 或浏览器观看 PeekPal

在 Mac 上[打开 PeekPal](../README.zh-CN.md#快速上手)，确认左上角显示的是你要看的项目。观看期间，让 Mac 保持唤醒。整台 Mac 只需配对一次、连接一个中继服务器。手机和浏览器会显示桌面窗口当前的项目，切换项目时会短暂重连。如果不想让其他项目出现在手机和浏览器上，请点击左下角的锁形图标，把窗口锁定在当前项目。关联工作树属于同一个项目。

## 通过 Wi-Fi 配对 iPhone

在同一个 Wi-Fi 网络下，iPhone 可以直连 Mac，无需设置中继。

1. [用 Xcode 构建并安装 iPhone 应用](iphone.md#developer-setup)。让两台设备连上同一个可信的 Wi-Fi 网络。
2. 在 Mac 上点击 **Pair iPhone**。在 iPhone 上打开 PeekPal，轻点 **Connect**。竖屏和横屏都可以，旋转屏幕后请拿稳手机约半秒，重新校准倾斜操控。如果系统询问是否允许访问本地网络，请允许。
3. 核对两台设备上的配对码。12 个字符完全一致才轻点 **Codes match**。只要有一个不同，就在 Mac 上点击 **Cancel**，检查设备和网络后[重新配对](iphone.md#first-flight)。
4. 确认 Mac 显示 **Connected**，iPhone 显示 **LIVE**。新版应用还会显示 **Wi-Fi**。如果只有 Mac 显示已连接，请立即点击 **Forget iPhone**，可能有其他设备抢先配对。

## 在浏览器中观看

无需安装 iPhone 应用。先[设置私有中继](#设置私有中继)，再用支持 WebGL 2 的浏览器打开 Codex 提供的链接，登录创建该站点的 ChatGPT 账号。

浏览器默认静音。轻点扬声器图标即可[开启音乐、音效或朗读](../web/README.md#audio)。

## 离开当前 Wi-Fi 后继续观看

1. 如果还没配对，先[通过 Wi-Fi 连接 iPhone 和 Mac](#通过-wi-fi-配对-iphone)。
2. 在 Mac 上[设置私有中继](#设置私有中继)。看到 **Sites live** 后，再让 iPhone 通过 Wi-Fi 直连一次 Mac，接收查看站点所需的令牌。更换站点地址或令牌后也要直连一次。
3. 离开当前网络后，应用会自动切换到 **LIVE · Relay**，回到前台且能直连时，应用会切回 **LIVE · Wi-Fi**。

新版 iPhone 应用支持通过兼容的中继朗读新标题。Mac 需选用 Kokoro 或 Qwen。**Voice** 大于零时，手机会请求语音，私密内容的短音频片段也会经过中继。将 **Voice** 调到零即可停止请求。

新装和升级后，**Background playback** 默认开启。保持连接且 **Music** 大于零时，锁屏或切换应用后会继续播放，可能暂停其他应用的音频。使用中继时会继续消耗流量，附近的人也可能听到项目内容。锁屏和控制中心的 PeekPal 卡片会显示当前标题，没有标题时显示 **Live agent updates**。即使关闭语音，旁人仍可能看到标题中的私密信息。锁屏上的 **Stop**（或 **Pause**）只结束本次播放。轻点天空，齿轮左侧会出现带声波的锁形按钮。轻点它可在 **On** 和 **Off** 之间切换。应用会记住你的选择。

连接中断时，锁屏会显示 **Reconnecting…**。本地音乐继续播放，手机最多重试五分钟。直连失败时，手机可以通过移动数据切换到已授权的中继。原本就在使用中继的会话会重试该中继。连接恢复后只播报新的标题，跳过中断或错过的语音。中继拒绝访问或你轻点 **Stop** 时，播放和重试都会停止。

Mac 和中继都更新后，最后一位远程观众离开约 12 秒后，Mac 会暂停上传工作动态，每五秒只发送一次空心跳。仅通过 Wi-Fi 直连不会唤醒中继。首次远程观看或重连可能需要等到下一次心跳。静音时仍会收到画面更新。

来电时，音乐和语音会暂停。通话结束后，如果 iOS 允许，PeekPal 会从暂停处继续播放音乐，自动重连并播报新标题。通话期间错过的内容不会补播。轻点 **Stop** 或断开耳机会取消自动恢复。如果 iOS 未允许恢复或已关闭应用，请重新打开 PeekPal。

## 设置私有中继

中继会把 Mac 上的工作动态发送到你的私有 ChatGPT 站点。请为 PeekPal 单独建一个只有你能访问的站点。

在 Mac 上打开 **Settings**。**Relay** 选项需要 5.0.0 或更高版本。找不到它时，请关闭 PeekPal 窗口，再重新运行启动命令。

看到 **Settings → Relay** 后，把下面这段话发给这台 Mac 上的 Codex。

> 请从 GitHub 的 `yysun/peekpal` 安装或复用我的私有 PeekPal Site，自动连接这台 Mac。若还没有服务令牌，请创建一个。按 `web/relay/SITES.md` 操作。

打开 **Settings → Relay**，确认状态为 **Sites live**。现在可以用浏览器打开 Codex 提供的链接，或让已配对的 iPhone 再直连一次 Mac。

## 从浏览器安装 Plane

想看自己的项目，就打开私有站点安装 **PeekPal Live**。从[公开演示页](https://yysun.github.io/peekpal/)安装的 **PeekPal Demo** 只展示示例数据。

在 iPhone 上，用 Safari 打开页面，轻点“分享”并选择“添加到主屏幕”。在 Mac 上，选择 Safari 的“文件 → 添加到程序坞”。[其他设备的安装方法](../web/README.md#install-plane)。

稳定版发布后，演示版从 GitHub Pages 获取更新。实时版在站点所有者部署新版后更新。如果仍看到旧版，请完全关闭应用再打开。

## 停止共享

在 Mac 上点击 **Settings → Relay → Stop**，PeekPal 会暂停共享并请求站点清除当前动态。重启后仍会保持暂停，直到你点击 **Start**。选择 **Advanced → Forget** 还会移除这台 Mac 上保存的凭据。

## 手机丢失后怎么办

发布密钥留在 Mac 上。iPhone 把 Sites 服务令牌保存在钥匙串里，这个令牌可以读取整个站点。

如果丢失的 iPhone 用过中继，请立即更换 Sites 服务令牌。仅在 Mac 上点击 **Forget iPhone** 无法撤销手机已有的令牌。更新站点凭据后，让可信设备再通过 Wi-Fi 直连一次 Mac。
