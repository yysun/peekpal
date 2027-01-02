# PeekPal

**English** · [简体中文](README.zh-CN.md)

**Follow Codex and Claude Code across projects in one live view.**

Each plane tracks a task. See when a command fails, an agent needs your answer, or work is done.

[Try Plane in your browser with sample data](https://yysun.github.io/peekpal/).

![An orange plane and two blue planes fly past a hot-air balloon over the Mediterranean.](docs/plane.jpg)

*Blue planes represent Codex, orange planes represent Claude Code, and a passing balloon marks a Git commit.*

Three more desktop views are available.

| Kart | Voyage | Living Type |
| --- | --- | --- |
| ![A kart rounds a bend on the track](docs/kart.jpg) | ![A spaceship flies through a nebula](docs/voyage.jpg) | ![A large headline above columns of task updates](docs/living-type.jpg) |

## Quick start

Supports macOS, Windows 11 x64 and Windows 10 x64 (preview). On Windows, use a local folder outside WSL.

### Install with Codex or Claude Code

In your project, ask your agent to install PeekPal.

> Set up PeekPal using the skill from GitHub yysun/peekpal.

### Install from a terminal

With Node.js 22 or later and Git installed, run this in your project folder.

```sh
npx "github:yysun/peekpal#semver:*"
```

First launch may download Godot (about 70 MB) and take a few minutes. Wait for `PeekPal watching`.

On first launch, the development build automatically adds `~/Applications/PeekPal.app` on macOS or **PeekPal** to the Windows Start menu. Reopen it from Spotlight or Start.

## Follow your work

Watch several chats across projects at once. In Plane, a yellow trail means **the agent needs your answer**. A failed command flashes **!!!**. A red trail means an error or usage limit stopped the task.

Replay the last hour, day or week while live monitoring continues. Music follows the pace of work and fades when idle. On Windows, idle fading currently requires the development build.

## Choose what to share

Lock the window to one project and its linked Git worktrees. Close other PeekPal windows to prevent them from taking over Relay.

PeekPal shows the start of your requests by default. You can hide them, but agent replies may still reveal sensitive details. Paired devices and Relay can receive excerpts of the original replies even when you see a summary.

## Voice and summaries

Hear updates in different voices for different chats. System voices need no download.

A local model can summarize updates in English or Chinese. The configured server receives chat excerpts, including updates from other projects when desktop voice is on and the window is unlocked.

[Desktop controls](docs/guide.md) · [Voice options](docs/guide.md#spoken-headlines) · [Local summaries](docs/guide.md#local-headlines)

## Watch on iPhone

Follow a Mac or Windows PC over Wi-Fi. The [iPhone app](docs/iphone.md#developer-setup) requires a Mac with Xcode to install.

Background playback and Apple Watch alerts are on by default. Private headlines can appear on the Lock Screen, Apple Watch or CarPlay even when voice is muted.

## Watch remotely

A [private ChatGPT Site](web/relay/SITES.md) brings updates to your browser or iPhone. On a shared Site, your phone can play updates from both computers.

**Closing the browser leaves sharing on.** Even without viewers, Relay receives filtered updates from every project the window follows, including agent replies and, by default, the start of your requests. Remote speech also passes through Relay. Stop uploads on your computer with **Settings → Relay → Stop**.

## License

PeekPal uses the [MIT License](LICENSE). The [Kenney Car Kit](app/kart/kit/License.txt) has its own license.
