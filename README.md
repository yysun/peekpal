# PeekPal

**English** · [简体中文](README.zh-CN.md)

**See what Codex Desktop and Claude Code are doing without switching back to chat.**

Put PeekPal on a second screen. Each plane tracks one task. If a command fails, the plane dips and swerves. A gold **?** tells you which chat needs an answer. Back from lunch? Replay the last hour.

[Try the browser demo with sample data](https://yysun.github.io/peekpal/) · [Quick start](#quick-start) · [Desktop controls](#desktop-controls) · [Watch on iPhone or in a browser](#watch-away-from-your-mac)

![An orange plane and two blue planes fly past a hot-air balloon over the Mediterranean.](docs/plane.jpg)

*In Plane, blue means Codex, orange means Claude Code, and a hot-air balloon marks a Git commit.*

## Quick start

On a Mac, you’ll need [Node.js 18 or later](https://nodejs.org/), [Git](https://git-scm.com/) and a local Codex Desktop or Claude Code chat. The [Windows x64 preview](docs/reference.md#windows-x64-preview) hasn’t been tested on a Windows PC yet.

PeekPal reads local chats across projects. It can show the start of your messages and your agent’s replies. [Check what’s visible before sharing your screen](#privacy).

### Use it from your agent

Paste this into the chat for the project you want to watch.

> Run `npx "github:yysun/peekpal#semver:*"` in this project.

Or open a terminal in the **exact folder your agent uses** and run the same command.

```sh
npx "github:yysun/peekpal#semver:*"
```

Approve the install if prompted. PeekPal downloads and verifies Godot if needed, then opens **Plane** on first launch.

Ask your agent **“What does this project do?”** The plane waggles its wings. Look at the top left for the project name and the agent’s current activity.

## Four ways to watch

[Switch views](docs/guide.md#switch-views) in the bottom-right corner.

| View | What you see | Activity | Tool failure | Git commit |
| --- | --- | --- | --- | --- |
| **Plane** | Planes fly in formation around a tiny Earth | Wings waggle, trails turn orange | The plane swerves in a gust | Hot-air balloon |
| **Voyage** | A ship flies through space | Stars light up | Red star | Planet |
| **Kart** | Karts race through a park | Glass cubes shatter | Red cube | Gold cup |
| **Living Type** | Sentences dissolve and reform in place | Text below the headline | Red text | Green text |

When a gold **?** pulses above a plane, open that chat. [Answer the form](docs/guide.md#questions-in-plane) or send a message there to clear the mark.

## Desktop controls

Start a task in another project and PeekPal follows it, even if the first task is still running. Click the **padlock** at the bottom left to stay with one project. Click again to [follow new tasks](docs/guide.md#follow-projects).

| To do this | Use |
| --- | --- |
| [Replay recent activity](docs/guide.md#replay) | **1** for the last hour, **2** for the last day, **3** for the last week |
| Pause or resume a replay | **Space** |
| Return to live activity | **Esc** during replay |
| Open [Settings](docs/guide.md#settings) | **Esc** in live view or the gear at bottom right |
| Mute or unmute music and sound effects | **M** |
| Turn spoken updates on or off | **V** |
| Show or hide flight instruments in live Plane | **I** |

Close the window to stop watching.

## Watch away from your Mac

Keep your Mac awake and PeekPal open in the folder you want to watch. Version 4.2.0 connects directly to your iPhone over Wi-Fi. **For live browser or cellular viewing, you’ll need the development build.**

| Where you want to watch Plane | What you need |
| --- | --- |
| [iPhone on the same Wi-Fi](#pair-your-iphone-over-wi-fi) | Build the app with Xcode and pair it once |
| [Browser](#watch-in-a-browser) | A WebGL 2 browser and a [private ChatGPT Site](#set-up-a-private-relay-with-chatgpt-sites). No iPhone app needed. |
| [iPhone on cellular or another network](#set-up-a-private-relay-with-chatgpt-sites) | The paired app and a private ChatGPT Site |

### Pair your iPhone over Wi-Fi

1. [Build and install the app with Xcode](docs/iphone.md#developer-setup). Join the same trusted Wi-Fi network on both devices.
2. Click **Pair iPhone** on your Mac. Open PeekPal on your iPhone in landscape and tap **Connect**.
3. Compare all 12 characters. If they match, tap **Codes match**. Otherwise, click **Cancel** on your Mac and [try again](docs/iphone.md#first-flight).

Look for **LIVE · Wi-Fi** on your iPhone to confirm the connection.

### Fly on iPhone

Tilt or drag to steer. Tap a plane for a stunt. You can [fly offline](docs/iphone.md#fly-offline) without a Mac.

### Set up a private relay with ChatGPT Sites

The relay sends live updates from your Mac to your private Site. [Open the development build](docs/guide.md#if-relay-is-missing), then send this to Codex in the project you want to share.

> Install or reuse my private PeekPal Site from GitHub `yysun/peekpal` and connect this Mac workspace automatically. Create a service token if needed. Follow `web/relay/SITES.md`.

Check **Settings → Relay** for **Sites live**. To pause sharing, click **Stop**. It stays off until you click **Start**.

For the iPhone app, [connect over Wi-Fi once more](docs/iphone.md#watch-away-from-wi-fi). The app switches to **LIVE · Relay** when you leave that network and back to **LIVE · Wi-Fi** when you return.

### Watch in a browser

After [relay setup](#set-up-a-private-relay-with-chatgpt-sites), open the link Codex gives you. Sign in with the ChatGPT account that owns the Site. The browser starts muted. Tap the speaker for [audio options](web/README.md#audio).

[Install Plane on your desktop or phone](web/README.md#install-plane) from the page you want to open. **PeekPal Demo** updates from GitHub Pages after stable releases. **PeekPal Live** updates from your private Site after its owner deploys a new version. Close and reopen the app to load it.

## Spoken updates and Ollama summaries

By default, PeekPal shows your agent’s own words. You can turn on speech and summaries separately.

- **[Listen to updates](docs/guide.md#spoken-headlines).** Press **V** to hear updates in English or Mandarin. You can use your computer’s voice without installing Ollama. Choose a voice and volume in **Settings → Voice**.
- **[Get shorter headlines](docs/guide.md#local-headlines).** Select an installed Ollama model beside the view picker. It summarizes each update and tracks up to four recent topics. In Plane, the topics that changed light up.

## Privacy

- **Before sharing your screen**, lock the project. The lock includes linked Git worktrees. To hide your words, set [Settings → Messages → Your messages](docs/guide.md#your-messages-on-screen) to **Off**. Agent replies still appear. Press **V** to turn off speech if it’s on.
- When you enable **Ollama summaries**, PeekPal sends chat excerpts, activity counts and the previous summary to your local model.
- **iPhone sharing** is off by default. The phone shows the paired folder’s name and activity. It disconnects when you switch to an unpaired folder and reconnects when you return.
- If you enable the [private relay](web/README.md#privacy-and-authorization), your Site receives activity, usage, headlines and topics, plus short voice clips when a browser listens. **Stop** asks the Site to clear the feed. **Advanced → Forget** also removes this workspace’s credentials from your Mac.

The publishing key stays on your Mac. Your iPhone stores the Sites service token in Keychain. That token can read the entire Site. **If you lose your phone, rotate the Sites service token.**

## Further documentation

[Setup and controls](docs/guide.md) · [Technical reference](docs/reference.md) · [Development](docs/guide.md#development) · [Changelog](CHANGELOG.md)

## License

PeekPal uses the [MIT License](LICENSE). The [Kenney Car Kit](app/kart/kit/License.txt) has its own license.
