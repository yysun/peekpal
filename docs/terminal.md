# PeekPal terminal setup and demo

This guide covers the standalone server and viewers. For the macOS skill, see the [PeekPal README](../README.md).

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
node "$HOME/peekpal/server/bin/peekpal.js" serve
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
/Applications/Godot.app/Contents/MacOS/Godot --path "$HOME/peekpal/clients/living-type" -- --project="$(pwd -P)"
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

[Voyage controls](../clients/voyage/README.md#move-around) · [Kart](../clients/kart/README.md) · [Plane](../clients/plane/README.md) · [Living Type replay](../clients/living-type/README.md#replay) · [Terminal commands and technical reference](reference.md)
