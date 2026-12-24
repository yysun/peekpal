# PeekPal

**English** · [简体中文](README.zh-CN.md)

**Follow your coding agent without switching back to chat.**

PeekPal turns a second screen into a live view of Claude Code and Codex Desktop on your Mac. Glance over to see whether a command failed or work finished. When you come back from a break, read a short summary or replay what you missed.

[Try the demo](#try-the-demo) · [Watch your own project](#watch-your-own-project) · [Replay what you missed](#replay-what-you-missed)

![Voyage showing a ship passing a ringed planet as a new project headline appears](docs/voyage-commit.jpg)

*That ringed planet is a Git commit. The headline ahead is the next project update.*

## Watch a project with the PeekPal skill

On macOS, [use the PeekPal skill](docs/skill.md#install) and ask Codex to **use $peekpal to watch this project**, or type **/peekpal** in Claude Code. Choose Plane, Voyage, Kart or Living Type in the bottom-right picker or ask for `$peekpal voyage`. The window follows the local Claude Code and Codex Desktop chats of the exact workspace and offers replay for the last hour, day or week. Progress messages can appear on screen. Close the window to stop. The skill handles Godot setup and runs without Node.js or Ollama. The terminal setup below is separate.

Optional local headlines are available from **No Ollama** beside the view picker. When enabled, the skill saves the latest story for this project and Codex account in a private JSON file under `~/.peekpal/skills/`. If no usable file exists, it reads the server’s project story once in read-only mode. That fallback may include other accounts or agents. Selecting a local chat model sends recent requests, progress, final answers, activity counts, the previous story and an initial README excerpt from Codex chats to Ollama on this Mac. Claude Code chats are not included. [How it works](docs/skill.md#local-headlines).

## Live activity

**Voyage** turns your coding session into a space flight. Tool calls light up as stars. A red star means a tool failed.

| While the agent works | When the update arrives |
| --- | --- |
| ![Bright engine trails while Claude runs a command](docs/voyage-active.jpg) | ![Dimmed engines and a new headline with four named stars](docs/voyage.jpg) |
| The engines flare. The top left shows Claude running a command. | The engines dim. A new headline appears with a star for each part of the story. |

Drag to look back at the route you’ve flown. Scroll or pinch to zoom out. Double-click to return to the ship.

**Kart** turns it into a race through a cartoon park. Each running task is a car: orange for Claude, blue for Codex. The car smashes a glass cube for every tool call, and every commit is a gold cup.

![Kart showing an orange race car about to smash glass cubes below a 3D headline](docs/kart.jpg)

**Plane** takes it on a flight around a small round Earth. Each running task is a plane, and several fly in formation. The trails from their wings change colour with every tool call, a failed one is a storm cloud, and every commit is a hot-air balloon.

![Plane showing an orange plane with coloured wing trails below a 3D headline, with two blue planes and a hot-air balloon ahead](docs/plane.jpg)

**Living Type** is for reading the details. See what changed and what’s still open, grouped by topic. Updated sentences dissolve into light and reform while the rest stays in place.

![Living Type showing what changed and what remains open under Live activity and Stories, with a failed command in red below](docs/living-type.jpg)

## Try the demo

Watch a failed command, a retry and a commit using sample chats. The demo never reads your chats or calls a model.

On your Mac, install Git and [Node.js 22.15+](https://nodejs.org/). Put [Godot 4.8](https://godotengine.org/download/macos/) in Applications. Paste this into Terminal to install PeekPal and launch Voyage.

```sh
git clone https://github.com/yysun/peekpal.git "$HOME/peekpal"
cd "$HOME/peekpal"
/Applications/Godot.app/Contents/MacOS/Godot --headless --path clients/voyage --import
npm run show:godot-space
```

Close the Voyage window, then try the same task in Living Type.

```sh
cd "$HOME/peekpal"
npm run show:godot
```

## Watch your own project

The viewer follows one project. The server saves [usage history](#usage-history) across all supported local projects. These steps assume you installed PeekPal in `~/peekpal` above.

### 1. Set up summaries once

Start [Ollama](https://ollama.com/) and download the model that writes project updates on your Mac.

```sh
ollama pull gemma4:e4b
```

### 2. Start PeekPal in the folder your agent uses

In Terminal, open your project folder. For Codex Desktop, use the exact workspace folder. Run this command and leave it running.

```sh
node "$HOME/peekpal/bin/peekpal.js" serve
```

### 3. Open your preferred view

Open a second Terminal tab in **the same project folder**. Pick one view and run its commands.

**Voyage**

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path "$HOME/peekpal/clients/voyage" -- --project="$(pwd -P)"
```

**Kart** (the first command is needed only once)

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path "$HOME/peekpal/clients/kart" --import
/Applications/Godot.app/Contents/MacOS/Godot --path "$HOME/peekpal/clients/kart" -- --project="$(pwd -P)"
```

**Plane**

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path "$HOME/peekpal/clients/plane" -- --project="$(pwd -P)"
```

**Living Type**

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path "$HOME/peekpal/godot" -- --project="$(pwd -P)"
```

### 4. Give your agent a task

Ask your agent to run a test and explain the result. Activity appears first. The local model updates the headline when it has something worth reporting.

On first launch, PeekPal waits for new messages. Next time, it restores your last saved story.

**To stop**, close the viewer and press **Ctrl+C** in the first terminal.

## Replay what you missed

PeekPal automatically replays work since your last visit, up to a week back. It skips through quiet stretches. Git changes appear only live, so replays don’t include commit planets. Commit effects cover all worktrees of the same local repository. Narration and uncommitted changes stay in the current project.

- **1**, **2** or **3** replay the last hour, day or week.
- **Space** pauses or resumes playback.
- **Esc** jumps to live activity.

## Usage history

PeekPal sends chat excerpts to Ollama on your Mac. It can also use your README for the first summary. Check important details against the original chat.

At startup and on replay, PeekPal saves usage counts, timestamps, model names, project and chat paths, and generated stories in `~/.peekpal/usage.sqlite`. It doesn’t store raw chats or commands there. **Keep this file private.** Summaries can contain sensitive details and survive chat deletion.

<details>
<summary>See time, tokens, failed tools and estimated cost by project</summary>

```sh
cd "$HOME/peekpal"
npm run --silent export
npm run --silent report
```

Costs use public API prices. Your subscription charges may differ.

</details>

## Troubleshooting

- **Disconnected?** Check that the server is running. Both terminals must start in the same project folder.
- **Missing activity?** Claude Code includes subfolders. Codex worktrees and subfolders count separately. PeekPal skips subagents, ChatGPT-hosted chats and Codex projects with mixed account identities.
- **No new story?** Codex reports tools when they finish. Tool calls alone don’t trigger summaries. Wait for a reply, then check the server for errors and run `ollama list` to confirm `gemma4:e4b` is installed.

[Voyage controls](clients/voyage/README.md#move-around) · [Kart](clients/kart/README.md) · [Plane](clients/plane/README.md) · [Living Type replay](clients/living-type/README.md#replay) · [Terminal commands and technical reference](docs/reference.md)
