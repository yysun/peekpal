# PeekPal

**English** · [简体中文](README.zh-CN.md)

**Watch Codex Desktop and Claude Code work, live** (macOS and [Windows x64 preview](docs/reference.md#windows-x64-preview)).

Glance at a second screen to see what your agents are working on, what changed and when they finish. Choose one of four Godot views, replay what you missed or use an optional local model to explain the changes.

**Watch on iPhone.** [Pair your iPhone with your Mac](docs/iphone.md) to watch Plane live over Wi-Fi. You’ll need Xcode to [build the app](docs/iphone.md#developer-setup).

[Quick start](#quick-start) · [Use it from your agent](#use-it-from-your-agent) · [Optional AI narration](#optional-ai-narration)

![An orange plane and two blue planes fly over Australia past a hot-air balloon, below the headline “Agents at work”](docs/plane.jpg)

*Plane with sample data. Orange is Claude Code, blue is Codex, and the hot-air balloon is a Git commit. In live Plane, click a commit balloon on desktop or tap it on iPhone to pop it.*

In live Plane, press **P** on desktop or tap **Photo** on iPhone to hide the controls and keep watching live headlines over the map. Click or tap once to restore the controls.

## Quick start

You’ll need [Node.js 18 or later](https://nodejs.org/) and [Git](https://git-scm.com/). PeekPal runs on macOS. The [Windows x64 preview](docs/reference.md#windows-x64-preview) hasn’t been tested on a Windows PC yet.

**1. Open a terminal in the exact folder your agent uses.** Run this command.

```sh
npx github:yysun/peekpal
```

Press **y** if prompted. PeekPal downloads and verifies Godot if needed, then opens in **Plane**. No AI model setup is required.

**2. Ask your agent to run a test.** Watch the top line for progress. If nothing appears, check that PeekPal and your agent are in the same folder. A parent folder won’t show sessions from its subfolders.

Switch views in the bottom-right corner. Press **M** to mute or **Esc** for [settings and controls](docs/guide.md#settings). Close the window to stop watching.

## Use it from your agent

Ask Codex Desktop or Claude Code to run the same command in the workspace you want to watch.

> Run `npx github:yysun/peekpal` in this project.

To switch the open window to Kart, ask it to run `npx github:yysun/peekpal kart`. [See all views](docs/guide.md#switch-views).

## Four ways to watch

| View | What you see | Failure | Git commit |
| --- | --- | --- | --- |
| **Plane** | Parallel tasks fly in formation around a small Earth. | Storm cloud | Hot-air balloon |
| **Voyage** | A ship flies through space. Each tool call lights up a star. | Red star | Planet |
| **Kart** | Cars race through a park, smashing glass cubes as tools run. | Red cube | Gold cup |
| **Living Type** | Progress as text. Updated sentences dissolve and reform in place. | Red text | Green text |

The top line shows who’s working and what they’re doing.

## Optional AI narration

By default, PeekPal shows progress and final answers directly from both agents. For summaries, open the **No Ollama** menu beside the view picker and select a local model. It summarizes your Codex and Claude Code chats in this project. PeekPal remembers the model you pick for each project. With a model selected, PeekPal restores the saved story on startup without contacting Ollama. Plane keeps the latest headline and topics visible when you send a message. Only agent progress and final answers trigger updates. Your messages provide context.

- **The headline** tells you what just changed.
- **Up to four labels** beside it show what you’ve been working on lately. Topics carry over across updates, so some may already be finished.
- **Living Type** expands each topic into what changed and what’s still open.

## Privacy and requirements

On macOS, [Pair iPhone](docs/iphone.md) shares live Codex and Claude Code progress, story headlines and up to four topics, enabled previews and tool labels, activity and Git counts over trusted Wi-Fi. The phone also gets estimated costs and the home city you chose or the main city of your Mac’s time zone. It does not receive your Mac’s location. The iPhone app is not in the App Store. You [build and sign it yourself](docs/iphone.md#developer-setup) with Xcode. Sharing is off by default. Reopening that workspace resumes it until you stop it.

PeekPal reads local sessions for the selected workspace. Progress can appear on screen. Plane, Voyage and Living Type also show the [start of your messages](docs/guide.md#your-messages-on-screen), which you can turn off in settings. With spoken headlines on, people nearby can hear project details. Git commit effects include other worktrees of the same repository.

With narration enabled, local Ollama receives requests, progress and answers from Codex and Claude Code chats, activity data, the previous story and an initial README excerpt. PeekPal saves the latest story under `~/.peekpal/skills/`.

## Further documentation

[Setup and controls](docs/guide.md) · [Technical reference](docs/reference.md) · [Development](docs/guide.md#development) · [Changelog](CHANGELOG.md)

## License

PeekPal is released under the [MIT License](LICENSE). The [Kenney Car Kit](app/kart/kit/License.txt) retains its own license.
