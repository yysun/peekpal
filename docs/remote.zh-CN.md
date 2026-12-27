# 用 iPhone 或浏览器观看 PeekPal

在 Mac 上[打开 PeekPal](../README.zh-CN.md#快速上手)，确认左上角显示的是你要看的项目。观看期间，让 Mac 保持唤醒。切换到其他文件夹时，原文件夹的共享会暂停。点击左下角的锁形图标，可以把窗口锁定在当前项目。关联工作树仍属于同一个项目，但每个文件夹都要单独配对。

## 通过 Wi-Fi 配对 iPhone

在同一个 Wi-Fi 网络下，iPhone 可以直连 Mac，无需设置中继。

1. [用 Xcode 构建并安装 iPhone 应用](iphone.md#developer-setup)。让两台设备连上同一个可信的 Wi-Fi 网络。
2. 在 Mac 上点击 **Pair iPhone**。横握 iPhone，打开 PeekPal，轻点 **Connect**。如果系统询问是否允许访问本地网络，请允许。
3. 核对两台设备上的配对码。12 个字符完全一致才轻点 **Codes match**。只要有一个不同，就在 Mac 上点击 **Cancel**，检查设备和网络后[重新配对](iphone.md#first-flight)。
4. 确认 Mac 显示 **Connected**，iPhone 显示 **LIVE**。新版应用还会显示 **Wi-Fi**。如果只有 Mac 显示已连接，请立即点击 **Forget iPhone**，可能有其他设备抢先配对。

## 在浏览器中观看

无需安装 iPhone 应用。先[设置私有中继](#设置私有中继)，再用支持 WebGL 2 的浏览器打开 Codex 提供的链接，登录创建该站点的 ChatGPT 账号。

浏览器默认静音。轻点扬声器图标即可[开启音乐、音效或朗读](../web/README.md#audio)。

## 离开当前 Wi-Fi 后继续观看

1. 如果还没配对，先[通过 Wi-Fi 连接 iPhone 和 Mac](#通过-wi-fi-配对-iphone)。
2. 在 Mac 上[设置私有中继](#设置私有中继)。看到 **Sites live** 后，再让 iPhone 通过 Wi-Fi 直连一次 Mac，接收查看站点所需的令牌。更换站点地址或令牌后也要直连一次。
3. 离开当前网络后，应用会自动切换到 **LIVE · Relay**，回来后切回 **LIVE · Wi-Fi**。通过中继观看时，iPhone 应用不支持语音朗读。

## 设置私有中继

中继会把 Mac 上的工作动态发送到你的私有 ChatGPT 站点。请为 PeekPal 单独建一个只有你能访问的站点。

在 Mac 上打开 **Settings**。4.2.0 版没有 **Relay** 选项。找不到它时，先关闭 PeekPal 窗口，在要观看的项目里把下面这段话发给 Codex。

> 请用支持自动设置 ChatGPT Sites 的 `yysun/peekpal` 开发版打开当前项目。使用 Node.js 22.13 或更高版本，在 PeekPal 源码目录中运行 `npm run dev:godot -- --project "/path/to/workspace"`，把路径替换成当前项目的完整路径。

看到 **Settings → Relay** 后，在同一个项目里把下面这段话发给 Codex。

> 请从 GitHub 的 `yysun/peekpal` 安装或复用我的私有 PeekPal Site，自动连接这台 Mac 的当前工作区。若还没有服务令牌，请创建一个。按 `web/relay/SITES.md` 操作。

打开 **Settings → Relay**，确认状态为 **Sites live**。现在可以用浏览器打开 Codex 提供的链接，或让已配对的 iPhone 再直连一次 Mac。

## 从浏览器安装 Plane

想看自己的项目，就打开私有站点安装 **PeekPal Live**。从[公开演示页](https://yysun.github.io/peekpal/)安装的 **PeekPal Demo** 只展示示例数据。

在 iPhone 上，用 Safari 打开页面，轻点“分享”并选择“添加到主屏幕”。在 Mac 上，选择 Safari 的“文件 → 添加到程序坞”。[其他设备的安装方法](../web/README.md#install-plane)。

稳定版发布后，演示版从 GitHub Pages 获取更新。实时版在站点所有者部署新版后更新。如果仍看到旧版，请完全关闭应用再打开。

## 停止共享

在 Mac 上点击 **Settings → Relay → Stop**，PeekPal 会暂停共享并请求站点清除当前动态。重启后仍会保持暂停，直到你点击 **Start**。选择 **Advanced → Forget** 还会移除 Mac 上这个工作区保存的凭据。

## 手机丢失后怎么办

发布密钥留在 Mac 上。iPhone 把 Sites 服务令牌保存在钥匙串里，这个令牌可以读取整个站点。

如果丢失的 iPhone 用过中继，请立即更换 Sites 服务令牌。仅在 Mac 上点击 **Forget iPhone** 无法撤销手机已有的令牌。更新站点凭据后，让可信设备再通过 Wi-Fi 直连一次 Mac。
