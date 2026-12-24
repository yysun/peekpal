# PeekPal

See what your coding agent is doing without switching back to the chat. PeekPal follows **Claude Code** and **Codex Desktop** on your Mac. It shows live activity on a second screen and uses a local model to summarize what changed and what’s still open.

## Choose a view

| [Living Type](godot/README.md) | [Voyage](godot-space/README.md) |
| --- | --- |
| ![Living Type showing a project headline, two workstreams and a failed command in red](docs/living-type.jpg) | ![Voyage showing a ship approaching a story headline surrounded by stars](docs/voyage.jpg) |
| Read the project update at a glance. New sentences form from particles while unchanged passages stay in place. Follow tool calls along the bottom and spot failures in red. | Watch the same work unfold in space. Tool calls light up as stars, Git commits become planets, and the engines dim when work finishes. |

## Try the demo

You’ll need macOS, Git, [Node.js](https://nodejs.org/) 22.15 or newer and [Godot](https://godotengine.org/download/macos/) 4.8. The commands below assume Godot is in Applications. The demos use sample chats and stories. They don’t read your chats or need Ollama.

Clone PeekPal and import Voyage’s sky textures once. There are no npm dependencies to install.

```sh
git clone https://github.com/yysun/peekpal.git "$HOME/peekpal"
cd "$HOME/peekpal"
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot-space --import
```

Run either demo from that folder. Close the window to stop it before trying the other one.

```sh
npm run show:godot        # Living Type
npm run show:godot-space  # Voyage
```

Both demos show the same task. Look for a failed command, a retry and a new headline as the work finishes.

## Watch your own project

For project summaries, install and start [Ollama](https://ollama.com/), then download the model once.

```sh
ollama pull gemma4:e4b
```

**Before you start**, the viewer shows one project, but the server saves usage history across all supported local projects. [See what gets saved](#usage-history).

**1. Start the server.** Open a terminal in the root of the project you want to follow. Leave this command running.

```sh
node "$HOME/peekpal/bin/peekpal.js" serve
```

**2. Open a viewer.** In a second terminal in that same project folder, choose one of these commands.

**Living Type**

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path "$HOME/peekpal/godot" -- --project="$(pwd -P)"
```

**Voyage**

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path "$HOME/peekpal/godot-space" -- --project="$(pwd -P)"
```

Prefer plain text? Run `node "$HOME/peekpal/bin/peekpal.js" watch` in that second terminal to print stories as they arrive.

**3. Give your agent a task.** For example, ask it to run a test and explain the result. Watch the activity line first. PeekPal restores the last saved story if one exists, then waits for new chat messages before asking the model for an update.

Close the viewer and press **Ctrl+C** in the server terminal to stop PeekPal.

## Live activity

The top line shows the current activity, elapsed time, tokens and estimated API cost. The estimate uses list prices and can differ from your subscription charges. Activity comes directly from local logs. Codex records tool calls when they finish.

Stories arrive separately. PeekPal combines work from both apps into one project update. The model may skip minor changes or misread a conversation. Check the original chat before relying on a summary.

**Back after a break?** Each viewer can replay what you missed since your last visit, up to a week. Git changes appear only live.

| Key | Action |
| --- | --- |
| **1** / **2** / **3** | Replay the last hour, day or week |
| **Space** | Pause or resume replay |
| **Esc** | Return to live activity |

In Voyage, drag to look around and scroll or pinch to zoom. Press **R** or double-click to resume the automatic camera.

## Usage history

PeekPal sends chat excerpts to Ollama on your Mac for summaries. The server listens on `127.0.0.1:4321` by default. The first summary can also use your project README.

At startup and when you request a replay, the server updates `~/.peekpal/usage.sqlite` across supported projects. It stores project and chat file paths, activity counts, timestamps, model names and generated stories. It doesn’t archive raw chat messages or commands. **Keep the database private.** Stories can include sensitive details, and saved history can outlive deleted chats.

To refresh history and see time, tool failures, tokens and estimated costs by project and week, run these commands from the PeekPal folder.

```sh
cd "$HOME/peekpal"
npm run --silent export
npm run --silent report
```

## Troubleshooting

- **Viewer says disconnected.** Check that the server is still running and both terminals are in the same project folder. Compare `pwd -P` in each.
- **No activity.** Codex Desktop must use the exact project folder. Worktrees and subfolders count separately. Claude Code includes subfolders. PeekPal skips subagents, ChatGPT-hosted chats and Codex projects with mixed account identities.
- **Activity appears but the story hasn’t changed.** Tool events alone don’t trigger summaries. Wait for a new reply, check the server terminal for errors and run `ollama list` to confirm `gemma4:e4b` is installed. Summaries run at least 20 seconds apart.

See the [technical reference](docs/reference.md) for custom ports, chat selection, the event stream, history API and development commands.
