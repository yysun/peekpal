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

## Local headlines

**No Ollama** is the default. Open the dropdown beside the view picker to query the local Ollama service for installed chat models. Select one to shorten the current live progress message and future updates. Choose **No Ollama** to stop and restore the original immediately. The choice lasts until the window closes.

For a fresh window, `$peekpal voyage --ollama` requests `gemma4:e4b`. Reopening a window keeps its current selection. If the list is empty, start Ollama with a local chat model installed and reopen the menu. PeekPal never downloads models.

Godot sends the filtered on-screen progress line and fixed instructions directly to `127.0.0.1:11434`. Use this only with a trusted local Ollama installation. Progress may contain private information. Session labels stay local to the viewer. A successful shorter answer is marked **Ollama** and can be inaccurate. The original stays visible on error or timeout. Replay uses the original text. Token and cost figures still refer to Codex activity.

## Install

The project-level [skill](../.agents/skills/peekpal/SKILL.md) lives in `.agents/skills/peekpal`. To use this checkout from other workspaces, link it once from the repository root with `ln -s "$PWD/.agents/skills/peekpal" "$HOME/.agents/skills/peekpal"` when that destination is free. Restart Codex if the skill is missing from the picker. For Claude Code, link the same folder to `$HOME/.claude/skills/peekpal`.

For a portable copy, run `godot-views/package.sh /path/to/new/peekpal` or extract the packaged `peekpal` folder into `~/.agents/skills/` or `~/.claude/skills/`. The package includes real files from the viewer sources and [common resources](../godot-common/README.md). It needs no checkout, Node.js, npm, server or additional model. The launcher imports assets in a local cache. Close and reopen PeekPal to load changed sources.

The launcher checks for a signed Godot 4.8 app in Applications. Otherwise it downloads the official Mac build into `~/Library/Caches/PeekPal/`, checks the release checksum and validates the signature and Gatekeeper assessment. A failed download can be retried. The archive does not redistribute Godot. See [Godot’s license and notices](https://godotengine.org/license/).

## What you see

The top right shows usage for the displayed turn during live activity and replay. The token count includes cached input and output. Thinking tokens are already included in output. The dollar figure estimates API-equivalent cost using [PeekPal’s rate table](../src/rates.json). Your subscription bill is separate. Unknown models show “cost unavailable”.

The footer counts matching sessions and active turns. In Plane, up to eight planes fly at once. Extra turns wait for a free plane while the viewer continues monitoring their events. A successful command turns the trail orange. A failed command creates a storm cloud. Turn starts and edits trigger a wing waggle. The first and third successful commands trigger a barrel roll and vertical loop. The camera stays on course.

Only the exact workspace counts. Aliases resolving to the same folder qualify. Subfolders and other worktrees stay separate. The viewer scans local session headers, then reads matching main Codex Desktop logs under `$CODEX_HOME/sessions` or `~/.codex/sessions`. It skips hosted chats, subagents, automation, missing identities and archived files. Chats from two Codex accounts changed within a day pause Codex and clear playback. Claude Code chats continue. Chats of an account used earlier stay out. A home without chats yet waits for the first one. An unreadable folder requires checking permissions.

For Claude Code, it reads the main chats of the last week that were started in this exact folder, under `$CLAUDE_CONFIG_DIR/projects` or `~/.claude/projects`. As in the CLI, a turn counts if it began in the folder or below it, because Claude's folder moves with every `cd`. Subagents are skipped, and so are chats started elsewhere that moved here later. Only text that Claude followed with more work can become a headline, never its final answer.

The latest eligible commentary becomes a floating headline. Some updates are withheld to limit exposure of command output, prompts and credentials. This filter cannot guarantee secrecy. A turn without commentary still shows tool activity. MCP, web, image and helper-agent calls appear as activity without their names or content. A turn that was quiet for 15 minutes before launch appears once it continues. PeekPal keeps filtered replay events in memory and writes diagnostic counts and event types to its cache.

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
