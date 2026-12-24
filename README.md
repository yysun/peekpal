# PeekPal

**English** · [简体中文](README.zh-CN.md)

**An agent skill for watching Codex Desktop and Claude Code work** (macOS and [Windows x64 preview](docs/reference.md#windows-x64-preview)).

Glance at a second screen to see what your agents are working on, what changed and when they finish. Choose one of four Godot views, replay what you missed or use an optional local model to explain the changes.

[Quick start](#quick-start) · [Optional AI narration](#optional-ai-narration)

![An orange plane and two blue planes fly over Australia past a hot-air balloon, below the headline “Agents at work”](docs/plane.jpg)

*Plane with sample data. Orange is Claude Code, blue is Codex, and the hot-air balloon is a Git commit.*

## Quick start

**1. Install.** Paste this into Codex Desktop or Claude Code on macOS or native Windows x64:

```text
Install the PeekPal skill from https://github.com/yysun/peekpal/tree/main/skills/peekpal
```

**2. Watch your project.** Open it in your agent. In Codex, ask `Use $peekpal to watch this project`. In Claude Code, type `/peekpal`. If the skill is missing, restart the agent.

**3. Give your agent a task,** such as running a test. PeekPal opens in **Plane**. Switch views in the bottom-right corner.

**4. Replay what you missed.** Press **1**, **2** or **3** for the last hour, day or week. **Space** pauses or resumes. **Esc** returns to live activity.

Close the window to stop watching.

On first launch, PeekPal downloads and verifies Godot 4.8 if needed. The skill needs [Node.js](https://nodejs.org/) 18 or later. For narration, start [Ollama](https://ollama.com/) with a local chat model installed. [Other install methods](docs/skill.md#install).

**Prefer a terminal?** With Git installed, run this in your project folder. It opens the same window without installing the skill.

```sh
npx github:yysun/peekpal
```

Add `plane`, `voyage`, `kart` or `live-type` to pick a view. [More about the terminal command](docs/skill.md#from-a-terminal).

**Windows x64 is a preview** and has not been tested on a Windows PC yet. It may not start or work fully. See the [requirements and known limits](docs/reference.md#windows-x64-preview).

## Four ways to watch

| View | What you see | Failure | Git commit |
| --- | --- | --- | --- |
| **Plane** | Parallel tasks fly in formation around a small Earth. | Storm cloud | Hot-air balloon |
| **Voyage** | A ship flies through space. Each tool call lights up a star. | Red star | Planet |
| **Kart** | Cars race through a park, smashing glass cubes as tools run. | Red cube | Gold cup |
| **Living Type** | Progress as text. Updated sentences dissolve and reform in place. | Red text | Green text |

The top line shows who’s working and what they’re doing.

## Optional AI narration

By default, PeekPal shows progress directly from both agents. For summaries, open the **No Ollama** menu beside the view picker and select a local model. It summarizes your Codex and Claude Code chats in this project. PeekPal remembers the model you pick for each project.

- **The headline** tells you what just changed.
- **Up to four labels** beside it show what you’ve been working on lately. Topics carry over across updates, so some may already be finished.
- **Living Type** expands each topic into what changed and what’s still open.

## Privacy and requirements

PeekPal reads local sessions for the selected workspace. Progress can appear on screen. Living Type also shows the [start of your messages](docs/skill.md#your-messages-on-screen), which you can turn off. Git commit effects include other worktrees of the same repository.

With narration enabled, local Ollama receives requests, progress and answers from Codex and Claude Code chats, activity data, the previous story and an initial README excerpt. PeekPal saves the latest story under `~/.peekpal/skills/`.

## Further documentation

[Setup and controls](docs/skill.md) · [Technical reference](docs/reference.md) · [Skill development](docs/skill.md#development) · [Changelog](CHANGELOG.md)

## License

PeekPal is released under the [MIT License](LICENSE). The [Kenney Car Kit](skills/peekpal/kart/kit/License.txt) retains its own license.
