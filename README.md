# PeekPal

**English** · [简体中文](README.zh-CN.md)

**See what Codex Desktop and Claude Code are doing without switching back to chat.**

PeekPal turns coding tasks into a live animation. Each plane represents one task. If a command fails, the plane swerves. A gold **?** appears above the plane when [your agent needs an answer](docs/guide.md#questions-in-plane).

Keep PeekPal beside your editor or on a second screen. Missed something? Press **1** to [replay the last hour](docs/guide.md#replay).

[Try the browser demo with sample data](https://yysun.github.io/peekpal/) · [Quick start](#quick-start) · [Watch on iPhone or in a browser](#watch-on-iphone-or-in-a-browser)

![An orange plane and two blue planes fly past a hot-air balloon over the Mediterranean.](docs/plane.jpg)

*In Plane, blue means Codex, orange means Claude Code, and a hot-air balloon marks a Git commit.*

## Quick start

On a Mac, you’ll need [Node.js 18 or later](https://nodejs.org/), [Git](https://git-scm.com/) and a local Codex Desktop or Claude Code chat. The [Windows x64 preview](docs/reference.md#windows-x64-preview) hasn’t been tested on a Windows PC yet.

PeekPal reads local chats across projects. It can show the start of your messages and your agent’s replies. [Check what’s visible before sharing your screen](#privacy).

Open a terminal in the **exact folder your agent uses** and run this command.

```sh
npx "github:yysun/peekpal#semver:*"
```

Approve the install if prompted. PeekPal downloads and verifies Godot if needed, then opens **Plane** on first launch.

Ask your agent **“What does this project do?”** The plane waggles its wings. Look at the top left for the project name and the agent’s current activity.

Use the [view menu](docs/guide.md#switch-views) at the bottom right to switch between **Plane**, **Voyage**, **Kart** and **Living Type**. Close the window to stop watching.

## Follow multiple projects in one window

PeekPal follows the latest task you start. For example, while Codex runs your API tests, you ask Claude Code to fix a button in a separate website project. PeekPal switches to the website while the tests keep running.

Click the **padlock** at the bottom left to stay with one project. Click it again to [resume automatic switching](docs/guide.md#follow-projects).

## Spoken updates and Ollama summaries

By default, PeekPal shows your agent’s own words. You can turn on speech and summaries separately.

- **[Listen to updates](docs/guide.md#spoken-headlines).** Turn on **Settings → Voice → Play on this Mac** to hear updates in English or Mandarin. You can use your computer’s voice without installing Ollama. Each viewer controls its own playback.
- **[Get shorter headlines](docs/guide.md#local-headlines).** Choose an installed Ollama model under **Settings → Headlines → Headline source**. The model summarizes each update and tracks up to four recent topics. Select **Agent messages** to return to the original updates. In Plane, the topics that changed light up.

## Watch on iPhone or in a browser

Keep your Mac awake and PeekPal open in the folder you want to watch. Version 4.2.0 connects directly to your iPhone over Wi-Fi. **To watch live in a browser or on another network, run the development build on your Mac.**

| Where you want to watch Plane | What you need |
| --- | --- |
| [iPhone on the same Wi-Fi](docs/iphone.md#first-flight) | Build the iPhone app with Xcode, then pair it with your Mac |
| [Browser](web/README.md#private-sites-deployment) | A WebGL 2 browser and a private ChatGPT Site. No iPhone app needed. |
| [iPhone on cellular or another Wi-Fi network](docs/iphone.md#watch-away-from-wi-fi) | The paired iPhone app and a private ChatGPT Site |

You can also [install Plane from your browser](web/README.md#install-plane) on your desktop or phone.

## Privacy

- **Before sharing your screen**, lock the project. The lock includes linked Git worktrees. To hide your words, set [Settings → Messages → Your messages](docs/guide.md#your-messages-on-screen) to **Off**. Agent replies still appear. To silence this Mac, turn off **Play on this Mac** in **Voice**. Check other viewers separately.
- When you enable **Ollama summaries**, PeekPal sends chat excerpts, activity counts and the previous summary to your local model.
- **iPhone sharing** is off by default. The phone shows the paired folder’s name and activity. It disconnects when you switch to an unpaired folder and reconnects when you return.
- A [private relay](web/README.md#privacy-and-authorization) shares activity, usage, headlines and topics with your Site. It also sends short voice clips when a browser listens. [Stop sharing](web/README.md#approve-the-mac-once) from your Mac. If you lose a phone with relay access, [rotate the Sites service token](docs/iphone.md#watch-away-from-wi-fi).

## Further documentation

[Setup and controls](docs/guide.md) · [Technical reference](docs/reference.md) · [Development](docs/guide.md#development) · [Changelog](CHANGELOG.md)

## License

PeekPal uses the [MIT License](LICENSE). The [Kenney Car Kit](app/kart/kit/License.txt) has its own license.
