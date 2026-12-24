# PeekPal

**English** · [简体中文](README.zh-CN.md)

**A macOS skill for watching Codex Desktop and Claude Code work.**

Glance at a second screen to see what your agents are working on, what changed and when they finish. Choose one of four Godot views, replay what you missed or use an optional local model to explain the changes.

[Install the skill](#installation) · [Getting started](#getting-started) · [Optional AI narration](#optional-ai-narration)

![An orange plane and two blue planes fly over Australia past a hot-air balloon, below the headline “Agents at work”](docs/plane.jpg)

*Plane with sample data. Orange is Claude Code, blue is Codex, and the hot-air balloon is a Git commit.*

## Four ways to watch

| View | What you see | Failure | Git commit |
| --- | --- | --- | --- |
| **Plane** | Parallel tasks fly in formation around a small Earth. | Storm cloud | Hot-air balloon |
| **Voyage** | A ship flies through space. Each tool call lights up a star. | Red star | Planet |
| **Kart** | Cars race through a park, smashing glass cubes as tools run. | Red cube | Gold cup |
| **Living Type** | Progress as text. Updated sentences dissolve and reform in place. | Red text | Green text |

The top line shows who’s working and what they’re doing.

## Optional AI narration

By default, PeekPal shows progress directly from both agents. For summaries, open the **No Ollama** menu beside the view picker and select a local model. It summarizes **Codex chats only**. Claude Code activity stays visible.

- **The headline** tells you what just changed.
- **Up to four labels** beside it show what you’ve been working on lately. Topics carry over across updates, so some may already be finished.
- **Living Type** expands each topic into what changed and what’s still open.

## Installation

On macOS, copy the entire [skills/peekpal](skills/peekpal) folder to the location for your agent. [Other install methods](docs/skill.md#install).

| Agent | Install location |
| --- | --- |
| Codex Desktop | `~/.agents/skills/peekpal` |
| Claude Code | `~/.claude/skills/peekpal` |

PeekPal downloads and verifies Godot 4.8 on first launch if needed. The skill runs without Node.js or a separate server. For narration, start [Ollama](https://ollama.com/) with a local chat model installed.

## Getting started

1. Open your project in Codex and ask `Use $peekpal to watch this project`, or type `/peekpal` in Claude Code.
2. Ask your agent to run a test. PeekPal opens in **Plane** by default. Switch views in the bottom-right corner or ask for `$peekpal voyage` in Codex.
3. Press **1**, **2** or **3** to replay the last hour, day or week. **Space** pauses or resumes. **Esc** returns to live activity.

Close the window to stop watching.

## Privacy and requirements

PeekPal reads local sessions for the selected workspace. Progress can appear on screen. Git commit effects include other worktrees of the same repository.

With narration enabled, local Ollama receives Codex requests, progress, answers, activity data, the previous story and an initial README excerpt. PeekPal saves the latest story under `~/.peekpal/skills/`. If it’s missing or unreadable, PeekPal may load a [previous server story](docs/skill.md#local-headlines) containing updates from other accounts or agents.

## Further documentation

[Skill setup and controls](docs/skill.md) · [Terminal setup and demo](docs/terminal.md) · [Technical reference](docs/reference.md) · [Skill development](docs/skill.md#development)

## License

PeekPal is released under the [MIT License](LICENSE). The [Kenney Car Kit](skills/peekpal/kart/kit/License.txt) retains its own license.
