# PeekPal

**English** · [简体中文](README.zh-CN.md)

**See what Codex Desktop and Claude Code are doing without switching back to chat.**

Keep PeekPal beside your editor or on a second screen. Each plane represents one task and reacts in real time to what your agent does.

[Try the browser demo with sample data](https://yysun.github.io/peekpal/). Open it online first. Offline playback depends on the browser keeping a cached copy.

![An orange plane and two blue planes fly past a hot-air balloon over the Mediterranean.](docs/plane.jpg)

*In Plane, blue means Codex, orange means Claude Code, and a hot-air balloon marks a Git commit.*

## Quick start

**Already sharing over Relay?** From 6.0.0, the Mac sends filtered changes, including visible replies, even when nobody is watching. To pause uploads, choose **Settings → Relay → Stop** before upgrading. [Update your relay first](web/README.md#upgrading-relay).

In the project you want to watch, ask Codex or Claude Code on your computer.

> Set up PeekPal using the skill from GitHub yysun/peekpal.

The agent can read the PeekPal skill directly. It checks your computer, starts the viewer, then offers summaries, voice and remote viewing. If it can’t find the skill, paste `https://github.com/yysun/peekpal/blob/main/skills/peekpal/SKILL.md` into the chat.

**Codex Desktop toolbar** · During setup, the skill offers to add **PeekPal** to your project’s [local environment](https://learn.chatgpt.com/docs/environments/local-environment). Accept to save the action under `.codex/environments/`. Next time, choose **PeekPal** in the top bar to launch the latest release in a separate window or reuse the running viewer.

If you open the PeekPal repository itself, **PeekPal**, **PeekPal Voyage** and **PeekPal Kart** run the code in your checkout.

Prefer the terminal? Install Node.js 18 or later and Git on macOS or [Windows x64 (preview)](docs/guide.md#windows-x64). Run one command in the project folder.

**Latest release (recommended)** — [`#semver:*`](docs/guide.md#from-a-terminal) picks the version for you.

```sh
npx "github:yysun/peekpal#semver:*"
```

**Development version** — runs the latest code from `main`, including unreleased changes.

```sh
npx "github:yysun/peekpal"
```

PeekPal stores settings, stories and pairing data in [`~/.peekpal`](docs/guide.md#storage) for your OS account. Settings apply across projects.

## Follow multiple projects

PeekPal follows new tasks across projects. Click the **padlock** at the bottom left to keep this window on one project. **The lock includes all linked Git worktrees.** Messages from any of them can appear on screen, on a paired iPhone and in a connected browser.

To share just that project over Relay, close other PeekPal windows. After 15 seconds without an update, another authorized window can share its project even while this window stays locked.

## Plane controls and wing trails

In Plane, a solid trail in the plane’s color means work is underway. Dashes mean the agent is waiting for a helper. Yellow means it has a question for you. Red marks an error or usage limit for five seconds.

Press **Q** for an airshow or **H** to fly home. Click the genre or track beside **LIVE** to skip to the next of seven shuffled music sets.

On Mac and in the private live web viewer, music fades to half its usual volume after two minutes without active tasks and to 5% after five minutes. When Codex or Claude Code starts work, the music returns to its usual volume. Each fade takes five seconds. Manual airshows play at normal volume.

## Voice and summaries

Turn on **Settings → Voice → Play on this Mac** to hear updates in English or Mandarin.

**Qwen TTS** runs locally on Apple silicon Macs and in the [Windows preview](docs/guide.md#windows-qwen). Windows uses Qwen 1.7B on NVIDIA CUDA when installed. Existing 0.6B installations still work on CUDA or OpenVINO. [Switch models](docs/guide.md#windows-qwen) by renaming one folder. The Mac model download is about 2 GB. To set up Qwen on a Mac, send this request to Codex.

> Set up Qwen TTS for PeekPal on this Mac. Follow the Qwen TTS section in `docs/guide.md` in the GitHub repository `yysun/peekpal`. Use the exact model version linked there and verify the installation.

Restart PeekPal, select **Settings → Voice → Engine → Qwen**, then pick an English or Mandarin voice to hear a sample.

**Local summaries** shorten updates before PeekPal reads them aloud. In **Settings → Headlines**, the OpenAI-compatible server defaults to Ollama. For Magnitude, change port `11434` to `10100` and click **Apply and check**. Both work locally with the API key blank.

Choose a model under **Headline source** to send it chat excerpts for all projects you follow. [Replay](docs/guide.md#replay) uses the same model to summarize each filtered agent update as you reach it. Choose **Agent messages** to stop model requests in both modes. [Server settings and privacy](docs/guide.md#local-headlines)

To set up Ollama, ask Codex for help.

> Set up local summaries for PeekPal on this Mac. Reuse an installed Ollama model if available. Follow `yysun/peekpal/docs/guide.md` on GitHub.

## Watch on iPhone

The iPhone app updates separately. Connect your iPhone to your Mac and ask Codex to build and install it.

> Build and install PeekPal on my iPhone using Xcode. Follow “Developer setup” in `yysun/peekpal/docs/iphone.md` on GitHub.

On the same Wi-Fi network, click **Pair iPhone** on your Mac and tap **Connect** on your iPhone. Confirm the pairing only if both codes match.

To hear live headlines on iPhone, select **Kokoro** or **Qwen** on your Mac and raise **Voice** on the phone. Over Relay, short speech clips pass through your private relay.

**Background playback is on by default.** With a live connection and **Music** above zero, music and spoken updates continue when you switch apps or lock your phone. Relay can use mobile data. Even with **Voice** muted, private headlines can appear on the Lock Screen. Tap the sky, then the lock beside the gear to turn [background playback](docs/iphone.md#listen-with-the-screen-locked-device-trial) off. **Stop** ends only the current session.

When the last Codex or Claude Code task ends, music fades to 50% of your **Music** setting after two minutes and 5% after five. When work resumes, the music returns to your chosen level. Each fade takes five seconds, even with the screen locked. **Voice** stays at its own level.

If the connection drops, the music on your phone keeps playing for up to five minutes while PeekPal reconnects. It can switch to your authorized Relay over mobile data. Voice resumes with new headlines and skips missed ones.

Calls pause playback. When iOS allows it, the same track resumes and PeekPal reconnects for new spoken headlines. **Stop** or unplugging headphones cancels automatic resumption.

## Deploy a relay server to ChatGPT Sites

Use ChatGPT Sites as a relay server so you can watch your agents work over the internet from your iPhone or a browser.

1. **Connect the desktop app.** Ask Codex to configure PeekPal on your Mac to send agent updates to the relay. This covers every project the window follows.

   > Install or reuse my private PeekPal Site from GitHub `yysun/peekpal` and connect this Mac automatically. Create a service token if needed. Follow `web/relay/SITES.md`.

   Check that **Settings → Relay** shows **Sites live**. Keep your Mac awake and PeekPal running. To save GPU, minimize the window.

2. **Watch in a browser.** Open the Site link from Codex and sign in with your ChatGPT account. Tap the speaker to adjust [Music, Voice and Effects](web/README.md#audio) independently. This browser remembers each level for the site. Drag to 0% to mute or tap the icon to restore the previous volume. Muting **Voice** stops speech requests. You can also [install Plane from your browser](web/README.md#install-plane).

3. **Watch on iPhone away from Wi-Fi.** After setup, connect your paired iPhone to your Mac once over Wi-Fi. When you leave that network, the app automatically switches to the relay.

Relay requires WebSockets even with **Voice** off. Each viewer receives activity and optional speech over one secure connection. The Mac skips periodic uploads. After ten seconds without a change, **Waiting for updates** replaces the last headline. Music keeps playing. Closing the viewer leaves sharing on. Choose **Settings → Relay → Stop** on the Mac to end uploads.

## Guides

[Setup and controls](docs/guide.md) · [iPhone](docs/iphone.md) · [Technical reference](docs/reference.md) · [Changelog](CHANGELOG.md)

## License

PeekPal uses the [MIT License](LICENSE). The [Kenney Car Kit](app/kart/kit/License.txt) has its own license.
