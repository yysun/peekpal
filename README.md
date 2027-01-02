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

The agent checks your computer, opens PeekPal and offers to set up shortcuts, local summaries and voice. It can also help you watch remotely if you ask.

### Install from a terminal

With Node.js 22 or later and Git installed, run this in your project folder.

```sh
npx "github:yysun/peekpal#semver:*"
```

First launch may download Godot (about 70 MB) and take a few minutes. Wait for `PeekPal watching`.

PeekPal automatically adds `~/Applications/PeekPal.app` on macOS or **PeekPal** to the Windows Start menu. Reopen it from Spotlight or Start.

## Follow your work

In Plane view, each active chat gets its own plane. You can watch up to eight at once across projects. Labels like **read** and **command** appear above the plane as the agent works. The headline shows progress updates and the agent’s final reply.

- **Working** — A solid trail follows the plane. It turns dashed while the agent waits for a helper.
- **Needs your answer** — The trail turns yellow. Return to the chat to reply.
- **Something went wrong** — A failed command flashes **!!!** above the plane. If an error or usage limit stops the task, the trail turns red.
- **Finished** — The trail disappears. The plane keeps cruising.

Replay the last hour, day or week while live monitoring continues. Music follows the pace of work and fades when idle.

## Choose what to share

Lock the window to one project and its linked Git worktrees. Close other PeekPal windows to prevent them from taking over Relay.

PeekPal shows the start of your requests by default. You can hide them, but agent replies may still reveal sensitive details. Paired devices and Relay can receive excerpts of the original replies even when you see a summary.

## Voice and summaries

Hear updates in different voices for different chats. System voices need no download. Ask Codex to set up Qwen TTS on a Mac with Apple silicon or a Windows x64 PC.

> Set up Qwen TTS for PeekPal on this computer. Follow “Windows Qwen” on Windows or “Qwen TTS” on Apple silicon in `yysun/peekpal/docs/guide.md` on GitHub. Check my hardware, use the pinned model for it and verify playback.

A local model can summarize updates in English or Chinese. The configured server receives chat excerpts, including updates from other projects when desktop voice is on and the window is unlocked. For local summaries with Ollama, send this request to Codex.

> Set up local summaries for PeekPal on this computer. Reuse an installed Ollama model if available. Follow “Local headlines” in `yysun/peekpal/docs/guide.md` on GitHub.

[Desktop controls](docs/guide.md) · [Voice options](docs/guide.md#spoken-headlines) · [Local summaries](docs/guide.md#local-headlines)

## Watch on iPhone

Follow a Mac or Windows PC over Wi-Fi. The [iPhone app](docs/iphone.md#developer-setup) requires a Mac with Xcode to install. Connect your iPhone to the Mac and ask Codex to install PeekPal.

> Build and install PeekPal on my iPhone using Xcode. Follow “Developer setup” in `yysun/peekpal/docs/iphone.md` on GitHub.

Background playback and Apple Watch alerts are on by default. Private headlines can appear on the Lock Screen, Apple Watch or CarPlay even when voice is muted.

## Watch remotely with ChatGPT Sites

Use a [private ChatGPT Site](web/relay/SITES.md) to follow your work in a browser or on your iPhone away from home.

Open PeekPal on your Mac or Windows PC, close Settings, and send this request to Codex on the same computer.

> Install or reuse my private PeekPal Site from GitHub `yysun/peekpal` and connect this computer automatically. Create a service token if needed. Follow `web/relay/SITES.md`.

Once **Settings → Relay** shows **Sites live**, keep your computer awake and PeekPal running.

- **Browser** — Open your private Relay site in a browser to follow your tasks live in Plane view.
- **iPhone** — Reconnect your paired phone to the computer over Wi-Fi once after setup. On a shared Site, your phone can play updates from both computers even when you select one.

## License

PeekPal uses the [MIT License](LICENSE). The [Kenney Car Kit](app/kart/kit/License.txt) has its own license.
