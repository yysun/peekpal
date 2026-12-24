# Shared Godot viewer resources

Edit these files here. Run `godot-common/stage.sh godot-views/plane` from the repository root before opening the project directly in Godot. The launcher, E2E runner and skill packager stage the resources automatically. The generated `common/` directory is ignored in the source project. The installed skill contains regular files.

| Resource | Responsibility |
| --- | --- |
| `host.gd` | Keep the reader and timeline alive, switch views, restore active turns and update the picker and footer. |
| `session.gd` | Select the Claude Code and Codex Desktop chats of the workspace and supply live events and replay snapshots. |
| `thread_log.gd`, `claude_log.gd` | Decode one Codex or Claude Code chat incrementally and filter its text. Keep the rules in step with `src/activity.js`. |
| `commit_watch.gd` | Track Git tips across the repository’s worktrees off the render thread and send aggregate counts to the live view. Session selection stays local to the workspace. |
| `model_picker.gd`, `ollama.gd` | Discover local chat models on request, recheck locality and schedule one story request at a time. |
| `story_cache.gd` | Read and atomically replace the latest JSON story for one workspace and verified owner. |
| `story_chat.gd`, `story.gd` | Read the optional SQLite fallback, select eligible Codex messages, format local story requests and merge workstreams using the [server prompt](../prompts/local-update.md). |
| `shell.gd` | Escape arguments and start every system program. Never call `OS.execute` directly. |
| `usage.gd` | Count tokens and estimate per-turn API cost using the same rate table as the CLI. |
| `replay.gd`, `controls.gd` | Select time ranges, pause, seek, restore live activity and handle keyboard input. |
| `activity.gd`, `pulse.gd`, `word.gdshader` | Track turns and render the activity line. |
| `chase.gd` | Camera input shared by 3D viewers. |

The [project skill](../.agents/skills/peekpal/SKILL.md) uses one session reader and replay timeline for Plane, Voyage, Kart and Living Type. The host swaps the visualization while the same reader continues watching. Keep session formats here and scene effects in the viewers. The existing CLI viewers retain their own entry points.
