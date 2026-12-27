# PeekPal

**English** · [简体中文](README.zh-CN.md)

**Watch Codex Desktop and Claude Code work, live** (macOS and [Windows x64 preview](docs/reference.md#windows-x64-preview)).

Watch your agents on a second screen. Choose from four views, replay missed updates, or listen to a local model narrate changes in your language (English or Mandarin).

**Watch in a browser.** [Try the HTML demo or watch your Mac live](#watch-away-from-your-mac) from another device.

**Watch on iPhone.** [Pair your iPhone with your Mac](docs/iphone.md) to watch Plane live over Wi-Fi, and [fly the plane yourself](#fly-on-iphone). You’ll need Xcode to [build the app](docs/iphone.md#developer-setup).

[Quick start](#quick-start) · [Use it from your agent](#use-it-from-your-agent) · [Ollama summaries and TTS](#ollama-summaries-and-tts)

![An orange plane and two blue planes fly toward the Mediterranean past a hot-air balloon, below the headline “Agents at work”](docs/plane.jpg)

*Plane with sample data. Orange is Claude Code, blue is Codex, and the hot-air balloon is a Git commit. In live Plane, click a commit balloon on desktop or tap it on iPhone to pop it.*

## Quick start

You’ll need [Node.js 18 or later](https://nodejs.org/) and [Git](https://git-scm.com/). PeekPal runs on macOS. The [Windows x64 preview](docs/reference.md#windows-x64-preview) hasn’t been tested on a Windows PC yet.

**Open a terminal in the exact folder your agent uses.** Run this command.

```sh
npx "github:yysun/peekpal#semver:*"
```

Confirm the installation if prompted. PeekPal downloads and verifies Godot if needed, then opens in **Plane**.

One window follows all your projects. When you start a new turn in Codex Desktop or Claude Code, PeekPal follows it. The top left shows the project name followed by the current activity. Click the padlock at the bottom left to **lock** the window to that project. Linked Git worktrees still count as the same project. Click again to resume [automatic switching](docs/guide.md#follow-projects).

Switch views in the bottom-right corner. Close the window to stop watching.

## Use it from your agent

Ask Codex Desktop or Claude Code to run the same command in the workspace you want to watch.

> Run `npx "github:yysun/peekpal#semver:*"` in this project.

To switch the open window to Kart, ask it to run `npx "github:yysun/peekpal#semver:*" kart`. [See all views](docs/guide.md#switch-views).

## Four ways to watch

| View | What you see | Events | Failure | Git commit |
| --- | --- | --- | --- | --- |
| **Plane** | Parallel tasks fly in formation around a small Earth. | Wing waggles, orange trails | Crosswind pushes the plane sideways, then it recovers | Hot-air balloon |
| **Voyage** | A ship flies through space. | Glowing stars | Red star | Planet |
| **Kart** | Cars race through a park. | Shattering glass cubes | Red cube | Gold cup |
| **Living Type** | Updated sentences dissolve and reform in place. | Text below headline | Red text | Green text |

The top line shows who’s working and what they’re doing. When an agent opens a [question form](docs/guide.md#questions-in-plane), a gold **?** pulses above its plane. Answer the form or send a message in that chat to clear it.

In live Plane, press **I** to show or hide the flight instruments. The coordinates below the compass follow your plane on the globe.

## Watch away from your Mac

The [Three.js viewer](web/README.md) runs Plane in a WebGL 2 browser. Open the [offline HTML demo](web/README.md#development) for sample activity. On the [public demo](web/README.md#public-pages-demo), **Watch live** opens your own private relay. You can also bookmark the relay directly.

Open PeekPal in the workspace you want to share. Keep it running and the Mac awake.

**Until the next release**, the `4.2.0` tag lacks the Relay tab. To try it now with Node.js 22.13 or newer, run `npm run dev:godot -- --project /path/to/workspace` from a checkout containing this feature instead of launching the tagged build.

In that workspace on your Mac, [ask Codex](web/relay/SITES.md) once.

> Install or reuse my private PeekPal Site from GitHub `yysun/peekpal` and connect this Mac workspace automatically. Create a service token if needed. Follow `web/relay/SITES.md`.

When **Sites live** appears, open the link from Codex and sign in with your ChatGPT account. To watch in the app, [connect your paired iPhone](docs/iphone.md#watch-away-from-wi-fi) once over Wi-Fi. It switches between **LIVE · Wi-Fi** and **LIVE · Relay** automatically. Tap the sky to show the gear for five seconds.

**Settings → Relay** shows the status. **Stop** keeps the connection and pauses sharing across restarts until you choose **Start**. **Advanced → Forget** removes the saved connection and opens a blank address field. You can enter another Site or leave it blank and ask Codex to reconnect.

The [private HTML viewer](web/README.md#audio) keeps the agent and activity fixed on the left. Elapsed time, token counts and estimated cost scroll only when space runs out. Tap the speaker in the bottom bar to change audio settings. The browser remembers your choices. Effects, music and spoken headlines start off. Tap the waveform to hear new Kokoro or Qwen headlines. The Mac’s phone voice mute setting applies.

## Fly on iPhone

Take the controls while your agents work, or fly offline without a Mac. Hold the phone steady in landscape for about a second to set the neutral angle. Small mint wings at the top bank with the phone and disappear when you level out.

| Gesture | What happens |
| --- | --- |
| Tilt the phone without touching the screen | Lower either side to turn that way. Tilt forward to dive or back to climb. |
| Drag left or right and hold | Bank and turn |
| Drag up and hold | Dive and speed up |
| Drag down and hold | Climb and slow down |
| Drag or pinch with two fingers | Look around or zoom |
| Tap a plane | Perform a stunt. A working plane also takes the lead. |
| Tap the sky | Recenter tilt and show the buttons. Tap again to recenter and hide the buttons and flight instruments. |

Dragging takes priority over tilt. Lift your finger to level out and set a new neutral angle.

Tap the three planes to start the airshow and the gold square to stop it. The other buttons show green flight instruments, fly the plane home and open settings. [See all iPhone controls](docs/iphone.md#fly-offline).

## Ollama summaries and TTS

PeekPal shows agent updates directly by default. Both features are optional and work independently.

**[Ollama summaries](docs/guide.md#local-headlines)** — Select a local model from the model picker. Each headline summarizes the latest agent update. Up to four recent topics stay in view across updates. In Plane, the topics that changed light up.

![Ollama summarizes PeekPal development. “Voice settings are now simpler” appears beside four topics — offline map, photo mode, balloons and voice settings. The last one is lit.](docs/ollama-headline.png)

**[Text-to-speech (TTS)](docs/guide.md#spoken-headlines)** — Press **V**, or turn on **Read aloud** in **Settings → Headlines**, to hear updates aloud. Choose how they sound in **Settings → Voice**.

![Headlines settings, where Read aloud turns speech on or off, with the Ollama model and headline language above it](docs/headlines-settings.png)

![Voice settings with Kokoro selected, English and Mandarin voice menus, and volume controls](docs/voice-settings.png)

## Privacy

By default, PeekPal checks local chats across projects for new turns. Lock the window before sharing your screen to keep other projects out. [Message previews](docs/guide.md#your-messages-on-screen), agent replies and spoken headlines can expose private details.

[Local Ollama](docs/guide.md#local-headlines) receives chat excerpts, activity counts and the previous story when enabled. PeekPal doesn’t read your README for summaries. [iPhone sharing](docs/guide.md#iphone) is off by default. The phone shows the paired folder’s name alongside live activity. The phone disconnects when the viewer switches to an unpaired folder and reconnects automatically when you return to the paired folder.

Relay sharing is opt-in. [Activity, usage, headlines and topics](web/README.md#privacy-and-authorization) can reveal private work. When a browser listens, short clips of the spoken headline also reach the relay. **Stop** requests that the Site clear the feed. **Forget** also removes this workspace’s credentials from the Mac. **Forget address** only clears the demo’s saved destination.

The Mac keeps the publishing key. The iPhone stores the Sites service token in iOS Keychain. That token can read the whole Site. **If the phone is lost, rotate the Sites token.**

## Further documentation

[Setup and controls](docs/guide.md) · [Technical reference](docs/reference.md) · [Development](docs/guide.md#development) · [Changelog](CHANGELOG.md)

## License

PeekPal is released under the [MIT License](LICENSE). The [Kenney Car Kit](app/kart/kit/License.txt) retains its own license.
