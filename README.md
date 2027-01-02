# PeekPal

**English** · [简体中文](README.zh-CN.md)

**A companion that watches your coding agents and keeps you informed.**

PeekPal follows Codex and Claude Code across your projects and turns their activity into live animations. It can also summarize their progress and read updates aloud.

See what your agents are doing, hear what they’ve accomplished, and know when they need your attention.

Keep PeekPal beside your editor or take it with you on your iPhone or in a browser.

Basic monitoring runs locally and requires no additional AI model or API key.

[Try Plane in your browser with sample data](https://yysun.github.io/peekpal/).

![An orange plane and two blue planes fly past a hot-air balloon over the Mediterranean.](docs/plane.jpg)

*In Plane view, each active chat gets a plane. Blue means Codex, orange means Claude Code, and a balloon marks a Git commit.*

You can also follow the same chats on a racetrack, in space or as text.

| Kart | Voyage | Living Type |
| --- | --- | --- |
| ![A kart rounds a bend on the track](docs/kart.jpg) | ![A spaceship flies through a nebula](docs/voyage.jpg) | ![A large headline above columns of task updates](docs/living-type.jpg) |

## Quick start

PeekPal runs on macOS, Windows 11 x64 and Windows 10 x64 (preview). On Windows, use a local folder outside WSL.

### Install with Codex or Claude Code

Open your project and send this message to your agent.

> Set up PeekPal using the skill from GitHub yysun/peekpal.

The agent checks your computer, opens PeekPal and offers to set up shortcuts, local summaries and voice. It can also help you watch remotely if you ask.

### Install from a terminal

With Node.js 22 or later and Git installed, run this in your project folder.

```sh
npx "github:yysun/peekpal#semver:*"
```

The first launch can take a few minutes if PeekPal needs to download Godot (about 70 MB). Wait for `PeekPal watching`.

PeekPal automatically adds `~/Applications/PeekPal.app` on macOS or **PeekPal** to the Windows Start menu. Reopen it from Spotlight or Start.

## Follow your work

When you start a task, PeekPal automatically switches to that project. The window title tells you which project you’re following. Lock the window to stay with that project and its linked Git worktrees.

Plane view shows up to eight active chats across projects. Labels above each plane show what the agent just did, such as **read** or **command**. The headline shows progress and the final reply from the selected project.

- **Working** — A solid trail follows the plane. It turns dashed while the agent waits for a helper.
- **Needs your answer** — The trail turns yellow. Return to the chat to reply.
- **Something went wrong** — A failed command flashes **!!!** above the plane. If an error or usage limit stops the task, the trail turns red.
- **Finished** — The trail disappears. The plane keeps cruising between tasks.

Replay the last hour, day or week while live monitoring continues. Music follows the pace of work and fades when idle.

[Desktop controls](docs/guide.md)

## Voice and summaries

**Listen while you work.** Different voices help you tell chats apart by ear. Your computer’s built-in voices need no download. For Qwen TTS on a Mac with Apple silicon or a Windows x64 PC, ask Codex to set it up.

> Set up Qwen TTS for PeekPal on this computer. Follow “Windows Qwen” on Windows or “Qwen TTS” on Apple silicon in `yysun/peekpal/docs/guide.md` on GitHub. Check my hardware, use the pinned model for it and verify playback.

**Get shorter updates.** A local model can summarize replies in English or Chinese. To use Ollama, send this request to Codex.

> Set up local summaries for PeekPal on this computer. Reuse an installed Ollama model if available. Follow “Local headlines” in `yysun/peekpal/docs/guide.md` on GitHub.

[Voice options](docs/guide.md#spoken-headlines) · [Local summaries](docs/guide.md#local-headlines)

## Watch on iPhone

Follow your Mac or Windows PC over Wi-Fi. You can keep listening with the screen locked. To [install the iPhone app](docs/iphone.md#developer-setup), connect your phone to a Mac with Xcode and ask Codex to build it.

> Build and install PeekPal on my iPhone using Xcode. Follow “Developer setup” in `yysun/peekpal/docs/iphone.md` on GitHub.

Background playback and Apple Watch alerts are on by default. Private headlines can appear on the Lock Screen, Apple Watch or CarPlay even when voice is muted.

## Watch remotely with ChatGPT Sites

When you’re away from home, a [private ChatGPT Site](web/relay/SITES.md) can relay updates from your computer to a browser or iPhone.

Open PeekPal on your Mac or Windows PC, close Settings, and send this request to Codex on the same computer.

> Install or reuse my private PeekPal Site from GitHub `yysun/peekpal` and connect this computer automatically. Create a service token if needed. Follow `web/relay/SITES.md`.

Once **Settings → Relay** shows **Sites live**, keep your computer awake and PeekPal running.

- **Browser** — Open your private Site in a browser to follow your tasks live in Plane view.
- **iPhone** — Reconnect your paired phone to the computer over Wi-Fi once after setup. On a shared Site, your phone can play updates from both computers even when you select one.

## Privacy and sharing

**Sharing is off by default.** On your own screen, PeekPal shows the start of each request. You can hide them, but agent replies may still reveal sensitive details.

- **Local summaries** — The model server you choose receives chat excerpts. With desktop voice on and the window unlocked, these can include updates from other projects.
- **iPhone and Relay** — Paired devices and your private Site can receive excerpts of original replies even when you see a summary. To share just one project over Relay, lock its window and close other PeekPal windows.

## License

PeekPal uses the [MIT License](LICENSE). The [Kenney Car Kit](app/kart/kit/License.txt) has its own license.
