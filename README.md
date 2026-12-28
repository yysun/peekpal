# PeekPal

**English** · [简体中文](README.zh-CN.md)

**See what Codex Desktop and Claude Code are doing without switching back to chat.**

Keep PeekPal beside your editor or on a second screen. Each plane represents one task and reacts in real time to what your agent does.

[Try the browser demo with sample data](https://yysun.github.io/peekpal/) · [Quick start](#quick-start) · [Voice and summaries](#voice-and-summaries) · [Watch on iPhone](#watch-on-iphone) · [Watch in a browser](#deploy-a-relay-server-to-chatgpt-sites)

![An orange plane and two blue planes fly past a hot-air balloon over the Mediterranean.](docs/plane.jpg)

*In Plane, blue means Codex, orange means Claude Code, and a hot-air balloon marks a Git commit.*

## Quick start

In the project you want to watch, ask Codex or Claude Code on your computer.

> Set up PeekPal using the skill from GitHub yysun/peekpal.

The agent can read the [PeekPal skill](skills/peekpal/SKILL.md) directly. It checks your computer, starts the viewer, then offers summaries, voice and remote viewing. If it can’t find the skill, paste `https://github.com/yysun/peekpal/blob/main/skills/peekpal/SKILL.md` into the chat.

Prefer the terminal? Run the [latest release](docs/guide.md#from-a-terminal) in the same folder on macOS or [Windows x64 (preview)](docs/guide.md#windows-x64).

```sh
npx "github:yysun/peekpal#semver:*"
```

## Follow multiple projects

PeekPal [switches projects automatically](docs/guide.md#follow-projects) when you start a new task. Click the **padlock** at the bottom left to stay on one project.

## Voice and summaries

Turn on **Settings → Voice → Play on this Mac** to [hear updates](docs/guide.md#spoken-headlines) in English or Mandarin.

**Qwen TTS** runs locally on Macs with Apple silicon. The model download is about 2 GB. To [set up Qwen](docs/guide.md#qwen-tts), send this request to Codex.

> Set up Qwen TTS for PeekPal on this Mac. Follow the Qwen TTS section in `docs/guide.md` in the GitHub repository `yysun/peekpal`. Use the exact model version linked there and verify the installation.

Restart PeekPal, select **Settings → Voice → Engine → Qwen**, then pick an English or Mandarin voice to hear a sample.

**Ollama summaries** shorten the updates before PeekPal reads them aloud. To set up Ollama, ask Codex for help.

> Set up local summaries for PeekPal on this Mac. Reuse an installed Ollama model if available. Follow `yysun/peekpal/docs/guide.md` on GitHub.

Choose the model under [Settings → Headlines → Headline source](docs/guide.md#local-headlines).

## Watch on iPhone

Connect your iPhone to your Mac and ask Codex to [install the app](docs/iphone.md#developer-setup).

> Build and install PeekPal on my iPhone using Xcode. Follow “Developer setup” in `yysun/peekpal/docs/iphone.md` on GitHub.

On the same Wi-Fi network, click **Pair iPhone** on your Mac and tap **Connect** on your iPhone. [Confirm the pairing](docs/iphone.md#first-flight) only if both codes match.

## Deploy a relay server to ChatGPT Sites

Use ChatGPT Sites as a relay server so you can watch your agents work over the internet from your iPhone or a browser.

1. **Connect the desktop app.** Ask Codex to configure PeekPal on your Mac to send agent updates to the relay. This covers every project the window follows. Click the padlock to share only one.

   > Install or reuse my private PeekPal Site from GitHub `yysun/peekpal` and connect this Mac automatically. Create a service token if needed. Follow `web/relay/SITES.md`.

   Check that **Settings → Relay** shows **Sites live**. Keep your Mac awake and PeekPal running.

2. **Watch in a browser.** Open the Site link from Codex and sign in with your ChatGPT account. You’ll see live updates from the desktop app. You can also [install Plane from your browser](web/README.md#install-plane).

3. **Watch on iPhone away from Wi-Fi.** After setup, [connect your paired iPhone to your Mac once over Wi-Fi](docs/iphone.md#watch-away-from-wi-fi). When you leave that network, the app automatically switches to the relay.

## Guides

[Setup and controls](docs/guide.md) · [Technical reference](docs/reference.md) · [Development](docs/guide.md#development) · [Changelog](CHANGELOG.md)

## License

PeekPal uses the [MIT License](LICENSE). The [Kenney Car Kit](app/kart/kit/License.txt) has its own license.
