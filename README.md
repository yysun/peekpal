# PeekPal

**English** · [简体中文](README.zh-CN.md)

**See what Codex Desktop and Claude Code are doing without switching back to chat.**

Keep PeekPal beside your editor or on a second screen. Each plane represents one task and reacts in real time to what your agent does.

[Try Plane in your browser with sample data](https://yysun.github.io/peekpal/).

![An orange plane and two blue planes fly past a hot-air balloon over the Mediterranean.](docs/plane.jpg)

*In Plane, blue means Codex, orange means Claude Code, and a passing balloon marks a Git commit. Desktop Plane shows counts of uncommitted files and local branches still unmerged into `main` in an umber headline after a turn and reads it aloud if Voice is on. Repeat reminders pause for 15 minutes per worktree.*

On desktop, use the bottom-right menu to switch from Plane to any of these views.

| Kart | Voyage | Living Type |
| --- | --- | --- |
| ![A kart rounds a bend on the track](docs/kart.jpg) | ![A spaceship flies through a nebula](docs/voyage.jpg) | ![A large headline above columns of task updates](docs/living-type.jpg) |

## Quick start

PeekPal supports macOS and Windows 11 x64. Windows 10 x64 remains in preview. On Windows, use a local folder outside WSL.

**Already using Relay?** [Update your relay first](web/README.md#upgrading-relay). Even when nobody is watching, your computer uploads filtered activity, including agent replies and, by default, the start of your requests. To pause uploads before upgrading, choose **Settings → Relay → Stop**.

Open the project you want to watch in Codex Desktop or Claude Code and ask your agent to set up PeekPal.

> Set up PeekPal using the skill from GitHub yysun/peekpal.

The agent checks your computer, opens PeekPal and offers to set up summaries, voice and remote viewing.

**Prefer the terminal?** Install Node.js 22 or later and Git. Run this command in your project folder to start the latest release. Approve the download when prompted.

**Using Codex CLI?** PeekPal 7.0.0 only follows Codex chats started in Desktop. The development version also follows interactive CLI sessions that record both account and user IDs. It skips `codex exec`.

```sh
npx "github:yysun/peekpal#semver:*"
```

On first launch, PeekPal downloads Godot (about 70 MB) if it isn’t already cached. Setup can take a few minutes. Wait for `PeekPal watching`.

To reopen PeekPal, go to **Settings → Shortcuts**. Choose **Codex toolbar** for the current project, **Claude Code** for the personal `/peekpal` command, or **Desktop** to follow new tasks across projects.

## Follow your work

Start a task and watch its plane. A solid trail in the plane’s color means the agent is working. A dashed trail means it’s waiting for a helper. **Yellow means the agent has a question for you.** Red signals an error or usage limit.

Press **Q** for an airshow or **H** to fly home. Click the genre or track beside **LIVE** to change the music. Music fades when work stops and returns when a task starts.

## Choose what to share

An unlocked window shows active chats across projects. When active chats span different repository names, each plane shows its repository underneath between events. Gold marks the repository behind the current headline. Each desktop headline starts with the repository name. Voice skips the label. New tasks select the project for messages, replay and sharing. Click the **padlock** at the bottom left to show only that project and its linked Git worktrees. To share only that project over Relay, close other PeekPal windows. Another authorized window can take over after 15 seconds without an update.

To keep your requests off screen and out of spoken updates, choose **Settings → Messages → Your messages → Off**. Agent headlines still appear on your desktop and connected viewers and can contain sensitive details.

PeekPal saves settings, stories and pairing data in `~/.peekpal` for your OS account. All projects share the same settings.

## Voice and summaries

In **Settings → Voice**, turn on **Play on this PC** or **Play on this Mac** to hear Codex and Claude Code updates from all active projects, one at a time. Lock the window to limit speech and headline model requests to the selected project and its worktrees. Your phone and browser still follow the selected project. With System, Kokoro or Qwen, each new live chat gets an unused voice so you can tell chats apart by ear. Once every voice has had a turn, PeekPal reuses idle voices first. With Qwen, a chat keeps the same voice in both languages.

For Shanghai dialect, choose **Engine → CosyVoice Wu** and **Chinese dialect → Shanghainese (上海话)** after [local setup](docs/guide.md#cosyvoice-wu). All chats use the same dialect. English stays in English. PeekPal also asks your headline model to write Chinese headlines and Echo in Shanghainese.

**Local speech.** [Kokoro](docs/guide.md#kokoro) runs on the CPU on Windows and Mac. Qwen TTS runs on Apple silicon Macs and is available in preview on Windows. On a Mac, the model download is about 2 GB. To install it, ask Codex.

> Set up Qwen TTS for PeekPal on this Mac. Follow the Qwen TTS section in `docs/guide.md` in the GitHub repository `yysun/peekpal`. Use the exact model version linked there and verify the installation.

Restart PeekPal, select **Qwen** under **Settings → Voice → Engine** and choose a voice to hear a sample.

**Shorter updates.** To summarize messages locally before they’re read aloud, ask Codex to set up Ollama.

> Set up local summaries for PeekPal on this Mac. Reuse an installed Ollama model if available. Follow `yysun/peekpal/docs/guide.md` on GitHub.

In **Settings → Headlines → Headline source**, choose a model. PeekPal sends chat excerpts from the selected project to the configured server. With desktop voice on and the window unlocked, it also sends filtered agent updates from other active projects individually. During replay, the same model summarizes each filtered agent update as it plays. Choose **Agent messages** to stop model requests for both live updates and replay.

Under **Settings → Messages → Your messages**, **On** shows and reads the start of your request. **Echo** shows and reads a short acknowledgment from the selected model. **Settings → Messages → Language** controls both Echo and agent headlines. **Automatic** follows the language of your message. Agent replies wait for the reading to finish. **Off** hides and silences both. Connected iPhones and web viewers receive these headlines too. Use Qwen, Kokoro or CosyVoice Wu to share speech.

In Plane on desktop, iPhone or the live web viewer, tap a generated headline or topic to read up to 300 characters of the original agent message as plain text. Tap again to return. Paired devices and the relay receive this filtered text along with the headline.

## Watch on iPhone

The iPhone app updates separately. Connect your iPhone to your Mac and ask Codex to install it.

> Build and install PeekPal on my iPhone using Xcode. Follow “Developer setup” in `yysun/peekpal/docs/iphone.md` on GitHub.

On trusted Wi-Fi, click **Pair iPhone** on your Windows PC or Mac and tap **Connect** on the phone. Choose the matching computer ID. Confirm only if both codes match. For speech, choose Qwen, Kokoro or CosyVoice Wu and raise **Voice** on the phone.

Use **Settings → Computer → Pair another** to add a computer. Choose **Automatic** and leave **Relay only** off on both computers to hear headlines from both over Wi-Fi. **Wi-Fi · 2** means both are connected. Check each computer under **Connection**, or tap **Disconnect** to pause both. On direct Wi-Fi, select a specific computer to follow only that one.

**Background playback is on by default.** When another app plays audio, PeekPal automatically silences music and effects and leaves media controls to that app. Keep **Voice** on for spoken updates. Set **Music** to zero to keep it muted after the other app stops. When PeekPal plays music, use **Previous** and **Next** on the Lock Screen or in Control Center to switch music genres. Private headlines can appear on the Lock Screen even when **Voice** is muted. To turn it off, tap the sky and open **Settings → Background playback**. **Stop** ends only the current session.

**Watch alerts are on by default.** Allow notifications and lock your iPhone with background playback running. Each new headline, question and successful task can alert your wrist. Filtered headlines can stay in Notification Center and appear in the Smart Stack on iOS 18 and watchOS 11 or later. Turn off **Settings → Watch alerts** to stop notifications and Live Activities.

**CarPlay.** With PeekPal music playing in the background, open **Now Playing** in CarPlay or glance at the media card on the dashboard. The latest headline appears below the PeekPal name and updates as work progresses. Passengers can see private headlines even when **Voice** is muted.

*Tested in CarPlay Simulator with a connected iPhone. In-car testing is still pending.*

## Watch remotely with ChatGPT Sites

Use a private Site to watch in a browser or on your iPhone away from home. Your Windows PC or Mac sends filtered updates from every project the window follows, even when nobody is watching. If you listen remotely, speech clips also pass through the relay.

> Install or reuse my private PeekPal Site from GitHub `yysun/peekpal` and connect this computer automatically. Create a service token if needed. Follow `web/relay/SITES.md`.

Check that **Settings → Relay** shows **Sites live**. Keep your computer awake and PeekPal running. A Mac and a Windows PC can share a Site with separate publishing keys. Update the Site and its database first, then the iPhone app. On a shared Site the phone can hear both computers even when you select one. **Relay · 2** means both sent recent updates. The browser shows one computer at a time.

- **Browser** — Open the link from Codex and sign in with your ChatGPT account. Tap the speaker to adjust music, voice and effects.
- **iPhone** — Connect your paired phone to your computer once over Wi-Fi after setup. Without Wi-Fi, PeekPal tries the selected computer’s Relay immediately and may use mobile data.

**Closing the viewer leaves sharing on.** To stop uploads, choose **Settings → Relay → Stop** on your computer.

## Guides

[Setup and controls](docs/guide.md) · [iPhone setup and troubleshooting](docs/iphone.md)

## License

PeekPal uses the [MIT License](LICENSE). The [Kenney Car Kit](app/kart/kit/License.txt) has its own license.
