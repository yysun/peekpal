# PeekPal

**English** · [简体中文](README.zh-CN.md)

**Watch Codex Desktop and Claude Code work, live** (macOS and [Windows x64 preview](docs/reference.md#windows-x64-preview)).

Glance at a second screen to see what your agents are working on, what changed and when they finish. Choose one of four Godot views, replay what you missed or use an optional local model to explain the changes.

**Take it with you on iPhone.** [Pair your phone](docs/iphone.md) with PeekPal on your Mac to watch live Plane over trusted Wi-Fi, with the same headlines, music and spoken voice from Kokoro or Qwen. Tap a plane for a named stunt, double-tap the sky to check uncommitted changes, or tap the screen and choose **Fly home**. You need to [build the app yourself](docs/iphone.md#developer-setup) with Xcode, as it is not in the App Store.

[Quick start](#quick-start) · [Use it from your agent](#use-it-from-your-agent) · [Optional AI narration](#optional-ai-narration)

![An orange plane and two blue planes fly over Australia past a hot-air balloon, below the headline “Agents at work”](docs/plane.jpg)

*Plane with sample data. Orange is Claude Code, blue is Codex, and the hot-air balloon is a Git commit.*

**Try the two-story demo.** From a checkout with Godot 4.8, Node.js and Git installed, run `npm run demo`. Watch “Agents at work · 看得见” turn into “It works. Committed! · 成功啦！” as a test fails, passes on retry and the change lands. The demo uses a temporary project and sample chats. The plane celebrates the commit with a vertical loop. The demo closes after 20 seconds.

## Quick start

You need [Node.js](https://nodejs.org/) 18 or later and [Git](https://git-scm.com/).

**1. Open PeekPal.** In a terminal, go to the exact folder your agent works in and run:

```sh
npx github:yysun/peekpal
```

The first time, press **y** to let `npx` install it. PeekPal opens in **Plane**. Switch views in the bottom-right corner, or name one in the command, as in `npx github:yysun/peekpal voyage`.

**2. Give your agent a task,** such as running a test, and watch it work.

White dots mark cities in **Plane**. Nearby names fade in as you approach. Zoom out for a few widely spaced names. An amber ring and house mark home when it’s in view. The map uses built-in city coordinates and never requests location access.

In live **Plane** view, click a plane for a solo stunt or press **Space** for a synchronized group stunt. Press **Q** to queue all 32 stunts in random order for the whole formation. Press **Q** again to finish the current stunt and stop. Press **H** to fly home, once around your city and on again. Press it again to move on earlier. Choose a city in **Settings → Home**. By default, both **H** and idle flight use the main city of your system’s time zone. If the zone has no city, the planes keep flying until you choose one.

Music follows your work across all four live views. Orchestral, Jazz Funk and Retro Synth are equally likely at startup. Both other sets play before a set repeats. In Plane, **Q** brings in the airshow score. Short sounds mark manual stunts, the start of a flight home, commits and your messages. **M** mutes or unmutes music and sound effects together. Use **−** and **+** to adjust both. Press **Esc** or click the gear for settings: your home city, separate music and effects volumes, the language of Ollama's headlines, which messages show, and all keys.

Press **V** to have new headlines read aloud in English or Mandarin. This is off at first and works with your computer's own voice. On macOS you can add the more natural [Kokoro or Qwen voices](docs/skill.md#spoken-headlines), which also run locally.

**3. Replay what you missed.** Press **1**, **2** or **3** for the last hour, day or week. **Space** pauses or resumes. **Esc** returns to live activity.

Close the window to stop watching.

On first launch, PeekPal downloads and verifies Godot 4.8 if needed. For narration, start [Ollama](https://ollama.com/) with a local chat model installed. [More about the terminal command](docs/skill.md#from-a-terminal).

**Windows x64 is a preview** and has not been tested on a Windows PC yet. It may not start or work fully. See the [requirements and known limits](docs/reference.md#windows-x64-preview).

## Use it from your agent

Install the PeekPal skill to open the same window without leaving Codex Desktop or Claude Code. Paste this into your agent:

```text
Install the PeekPal skill from https://github.com/yysun/peekpal/tree/main/skills/peekpal
```

Then type `/peekpal` in Claude Code, or ask Codex `Use $peekpal to watch this project`. You can also ask your agent to switch views. If the skill is missing, restart the agent. [Other install methods](docs/skill.md#install).

## Four ways to watch

| View | What you see | Failure | Git commit |
| --- | --- | --- | --- |
| **Plane** | Parallel tasks fly in formation around a small Earth. | Storm cloud | Hot-air balloon |
| **Voyage** | A ship flies through space. Each tool call lights up a star. | Red star | Planet |
| **Kart** | Cars race through a park, smashing glass cubes as tools run. | Red cube | Gold cup |
| **Living Type** | Progress as text. Updated sentences dissolve and reform in place. | Red text | Green text |

The top line shows who’s working and what they’re doing.

## Optional AI narration

By default, PeekPal shows progress directly from both agents. For summaries, open the **No Ollama** menu beside the view picker and select a local model. It summarizes your Codex and Claude Code chats in this project. PeekPal remembers the model you pick for each project. With a model selected, PeekPal restores the saved story on startup without contacting Ollama. Plane keeps the latest headline and topics visible when you send a message. Only agent progress and final answers trigger updates. Your messages provide context.

- **The headline** tells you what just changed.
- **Up to four labels** beside it show what you’ve been working on lately. Topics carry over across updates, so some may already be finished.
- **Living Type** expands each topic into what changed and what’s still open.

## Privacy and requirements

On macOS, [Pair iPhone](docs/iphone.md) shares live Codex and Claude Code progress, story headlines and up to four topics, enabled previews and tool labels, activity and Git counts over trusted Wi-Fi. The phone also gets estimated costs and the home city you chose or the main city of your Mac’s time zone. It does not receive your Mac’s location. The iPhone app is not in the App Store. You [build and sign it yourself](docs/iphone.md#developer-setup) with Xcode. Sharing is off by default. Reopening that workspace resumes it until you stop it.

PeekPal reads local sessions for the selected workspace. Progress can appear on screen. Plane, Voyage and Living Type also show the [start of your messages](docs/skill.md#your-messages-on-screen), which you can turn off in settings. With spoken headlines on, people nearby can hear project details. Git commit effects include other worktrees of the same repository.

With narration enabled, local Ollama receives requests, progress and answers from Codex and Claude Code chats, activity data, the previous story and an initial README excerpt. PeekPal saves the latest story under `~/.peekpal/skills/`.

## Further documentation

[Setup and controls](docs/skill.md) · [Technical reference](docs/reference.md) · [Skill development](docs/skill.md#development) · [Changelog](CHANGELOG.md)

## License

PeekPal is released under the [MIT License](LICENSE). The [Kenney Car Kit](skills/peekpal/kart/kit/License.txt) retains its own license.
