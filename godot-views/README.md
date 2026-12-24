# PeekPal views

On macOS, ask Codex to **use $peekpal to watch this project**, or type **/peekpal** in Claude Code. Keep the window private. Progress messages from the matching local Claude Code and Codex Desktop chats can appear on screen.

## Switch views

Use the picker in the bottom right, or name a view when invoking the skill. The same window keeps watching the same workspace. A paused replay stays at the same position.

| Request | View |
| --- | --- |
| `$peekpal plane` | Propeller planes fly over a small Earth. Also accepts `plan`. |
| `$peekpal voyage` | A ship passes stars and floating headlines. |
| `$peekpal kart` | Karts race through a park. |
| `$peekpal live-type` | Living Type animates progress as text. Also accepts `living-type`. |

Without a view, PeekPal focuses the existing window or starts in Plane. Close the window to stop.

Plane shows **go!** at turn start and again for a follow-up message in the same Codex turn. The cue carries no message text and keeps the same plane and stunt sequence.

With an eligible session open, Plane shows balloons for new commits across all worktrees of the same local Git repository, including detached worktrees. Kart shows cups and Voyage shows planets. The viewer checks Git about every two seconds and shows up to three effects per advancing worktree per scan. Each worktree starts at the commit seen on discovery or branch switch. Amendments and fast-forwards to an already observed worktree tip add no balloons. Git is optional.

Only aggregate commit and change counts cross worktrees. Narration, session counts, replay, usage and saved stories stay scoped to the selected workspace.

## Local headlines

First use needs no PeekPal server or database. Direct progress comes from local sessions. When you select a local model without saved history, the first meaningful update starts the story and later updates fill in the topics.

**No Ollama** is the default. Open the dropdown beside the view picker to query the local Ollama service for installed chat models. Selecting one enables project stories for this window. This gives the local model access to more than the visible progress line. Choose **No Ollama** to stop and restore the original immediately. The choice lasts until the window closes.

For a fresh window, `$peekpal voyage --ollama` requests `gemma4:e4b`. Reopening a window keeps its current selection. If the list is empty, start Ollama with a local chat model installed and reopen the menu. PeekPal never downloads models.

With local stories enabled, Godot sends recent user requests, progress, final answers, session state, activity counts and the previous on-screen story directly to Ollama at `127.0.0.1:11434`. The first story also includes the project name and up to 1 KiB from its root README when available. Use a trusted local model. Chat excerpts and the README can contain private information. Stories read Codex chats only. Claude Code chats never go to Ollama, and their activity stays visible.

Godot packages the [same instructions](../prompts/local-update.md) and uses the same story format as the server. It watches this skill’s eligible Codex Desktop sessions only. It starts from current active turns, combines subsequent changes and starts at most one generation every 20 seconds. Tool activity alone cannot start generation.

Each meaningful model update replaces one private JSON file in `~/.peekpal/skills/`. Its name hashes the physical workspace path and Codex account and user IDs. The file contains a version, headline, context and up to four workstreams in plain text. It can contain sensitive project details. Prompts and session logs are excluded. Set `PEEKPAL_HOME` to change the storage root.

When you select a model, the skill waits for an eligible account and restores its JSON story once. If it is missing or unusable, the skill tries `usage.sqlite` in the same storage root in read-only mode. **The SQLite fallback is keyed only by project path and may include other accounts or agents.** Those topics can carry into your next saved update. The skill never creates or updates SQLite. If neither source works, the story starts fresh. **No Ollama** skips both stores and leaves existing files in place. To forget a skill story, close the viewer and delete its JSON file. The SQLite fallback remains available.

A meaningful update changes up to two workstreams. Four stay on screen across turns. Living Type shows what changed and what remains open. Other views show the short topic labels. The **Ollama** footer marks generated content, which can be inaccurate. Routine or failed updates leave the last story in place. Until the first story arrives, the viewer shows filtered progress. Changing models starts again from saved history. Losing access or withdrawing sessions clears the current story. Replay uses the original progress and token figures still refer to Claude Code and Codex activity.

## Install

For GitHub installs, point Codex’s skill installer at the published directory URL `https://github.com/yysun/peekpal/tree/<ref>/skills/peekpal`. Replace `<ref>` with a branch or tag containing the generated folder. For manual installation, copy the entire `skills/peekpal` directory into `~/.agents/skills/` on macOS. The first launch needs an installed Godot 4.8 or internet access.

Maintainers run `./scripts/build-skill.sh` from the repository root with Godot 4.8 installed. The script copies all four views into one portable project, imports a temporary copy and launches each view headlessly. Only the portable sources and assets ship. Commit [skills/peekpal](../skills/peekpal) alongside the source changes. Run `./scripts/build-skill.sh --check` to compare the folder with a fresh build. Edit the development sources and regenerate the folder.

The project-level [skill](../.agents/skills/peekpal/SKILL.md) lives in `.agents/skills/peekpal`. To use this checkout from other workspaces, link it once from the repository root with `ln -s "$PWD/.agents/skills/peekpal" "$HOME/.agents/skills/peekpal"` when that destination is free. Restart Codex if the skill is missing from the picker. For Claude Code, link the same folder to `$HOME/.claude/skills/peekpal`.

For a portable copy, run `godot-views/package.sh /path/to/new/peekpal` or extract the packaged `peekpal` folder into `~/.agents/skills/` or `~/.claude/skills/`. The package includes real files from the viewer sources and [common resources](../godot-common/README.md). It needs no checkout, Node.js, npm, server or additional model. The launcher imports assets in a local cache. Close and reopen PeekPal to load changed sources.

The launcher checks for a signed Godot 4.8 app in Applications. Otherwise it downloads the official Mac build into `~/Library/Caches/PeekPal/`, checks the release checksum and validates the signature and Gatekeeper assessment. A failed download can be retried. The skill does not redistribute Godot. See [Godot’s license and notices](https://godotengine.org/license/).

## What you see

The top right shows usage for the displayed turn during live activity and replay. The token count includes cached input and output. Thinking tokens are already included in output. The dollar figure estimates API-equivalent cost using [PeekPal’s rate table](../src/rates.json). Your subscription bill is separate. Unknown models show “cost unavailable”.

The footer counts matching sessions and active turns. In Plane, up to eight planes fly at once. Extra turns wait for a free plane while the viewer continues monitoring their events. A successful command turns the trail orange. A failed command creates a storm cloud. Turn starts and edits trigger a wing waggle. The first and third successful commands trigger a barrel roll and vertical loop. The camera stays on course.

Only sessions in the exact workspace count. Aliases resolving to the same folder qualify. Subfolders and other worktrees stay separate. The viewer scans local session headers, then reads matching main Codex Desktop logs under `$CODEX_HOME/sessions` or `~/.codex/sessions`. It skips hosted chats, subagents, automation, missing identities and archived files. Chats from two Codex accounts changed within a day pause Codex and clear playback. Claude Code chats continue. Chats of an account used earlier stay out. A home without chats yet waits for the first one. An unreadable folder requires checking permissions.

For Claude Code, it reads the main chats of the last week that were started in this exact folder, under `$CLAUDE_CONFIG_DIR/projects` or `~/.claude/projects`. As in the CLI, a turn counts if it began in the folder or below it, because Claude's folder moves with every `cd`. A nested Git worktree counts as its own workspace. Subagents are skipped, and so are chats started elsewhere that moved here later. Only text that Claude followed with more work can become a headline, never its final answer.

In direct mode, the latest eligible commentary becomes a floating headline. Some updates are withheld to limit exposure of command output, prompts and credentials. This filter cannot guarantee secrecy. A turn without commentary still shows tool activity. MCP, web, image and helper-agent calls appear as activity without their names or content. A turn that was quiet for 15 minutes before launch appears once it continues. PeekPal keeps filtered replay events in memory and writes diagnostic counts and event types to its cache.

## Replay

Use **1**, **2**, **3** or the bottom controls for the last hour, day or week. **Space** pauses or resumes. Drag the slider to seek. **Escape** or **Live** returns to current activity. Live monitoring continues while replay is open. Replay uses local event timestamps, up to 5,000 recent events per session and up to 900 per playback. A partial replay is marked. No previous-visit tracking or automatic playback.

## Development

From the repo root, run `.agents/skills/peekpal/live.sh` in the workspace to watch, or use its absolute path from a different project. Before opening the independent Plane project directly in Godot, run `godot-common/stage.sh godot-views/plane`. Edit shared code under `godot-common/`. Packaging and the E2E runner copy it automatically.

```sh
npm run test:skill
node godot/e2e.mjs --path godot-views/plane
node godot/e2e.mjs --path godot-views/plane --show
/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot-views/plane --script res://motion_test.gd
```

Only the test harness uses Node.js. The motion test injects events without a log, so the initial unavailable status is expected. The original Plane retains the server and history tests.

The project-level host owns the reader, picker and replay. Viewer adapters reuse the existing scene scripts in separate resource directories. `skill.test.mjs` checks the reader and launcher without a window. Kart includes the [Kenney Car Kit license](../godot-kart/kit/License.txt).
