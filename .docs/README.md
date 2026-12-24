# Docs index

Code is the truth for behavior. Dated records under `reqs/`, `plans/` and `done/`, and the specs in `tests/`, are history: confirm their rules against the code and the living docs below.

| Area | Covers | Living doc | Status |
|---|---|---|---|
| Setup and first use | Demo, watching a project, replay keys, privacy, troubleshooting | [README](../README.md), [简体中文](../README.zh-CN.md) | current |
| Commands and settings | `serve`, `watch`, `prompt`, dev and test commands, ports, credentials · `bin/`, `src/viewer.js`, `package.json`, `e2e/` | [Terminal](../docs/reference.md#terminal-and-development), [server settings](../docs/reference.md#usage-history), [prompt and tests](../docs/reference.md#saved-prompt) | current |
| Chat sources | Which Claude Code and Codex chats count, and what is skipped · `src/claude-chats.js`, `src/read-story-chats.js`, `src/session-files.js`, `src/archive.js`, `src/history.js`, `src/conversation.js` | [Which chats count](../docs/reference.md#which-chats-count) | current |
| Stories | When the model runs, how stories merge, Ollama · `src/ollama-story.js`, `src/story-updates.js`, `src/story-prompt.js`, `src/session-wakeup.js`, `src/project-evidence.js`, `prompts/` | [How narration starts](../docs/reference.md#how-narration-starts) | current |
| Stream and live activity | `/stories`, event fields, privacy, cost estimates · `src/stream.js`, `src/activity.js`, `src/git-totals.js`, `src/pricing.js` | [Story stream](../docs/reference.md#story-stream) | current |
| Usage history | `export`, `report`, `/history`, the SQLite store · `src/usage-*.js` | [Usage history](../docs/reference.md#usage-history) | current |
| Living Type | Text viewer, replay, restart on save, shared viewer checks · `godot/` | [Living Type](../godot/README.md) | current |
| Voyage | Space flight viewer, camera, event effects, ship speed · `godot-space/` | [Voyage](../godot-space/README.md) | current |
| Kart | Race viewer, cubes and labels, cups, car speed · `godot-kart/` | [Kart](../godot-kart/README.md) | current |
| PeekPal skill | Installation, exact workspace, direct logs, four views, commit effects, optional local stories, per-account JSON storage, replay, usage and portable build · `.agents/skills/peekpal/`, `godot-views/`, `godot-common/` | [Skill](../godot-views/README.md), [shared resources](../godot-common/README.md) | current |
| Plane | Flight viewer, the Earth and its route, trails, balloons, plane speed · `godot-plane/` | [Plane](../godot-plane/README.md) | current |

## Not yet covered

- **ChatGPT-hosted chats:** why the integration was removed, and what to prove before trying again. See the [trial record](done/2026/12/23/chatgpt-trial.md).
- **Product principles:** one project per screen, all workstreams visible, settled text stays still. See the [live project stories requirements](reqs/2026/12/16/req-live-project-stories.md), partly superseded.
- **Internal design decisions:** the separate activity reader, turn rules, export in a child process. See the [live activity plan](plans/2026/12/23/plan-live-activity.md) and [usage history plan](plans/2026/12/23/plan-usage-history.md).
- **Usage history trial:** when to keep or drop the feature. See the [usage history requirements](reqs/2026/12/23/req-usage-history.md).
- **Visual design:** why the viewers look as they do, and which looks were tried and dropped. See the reconstructed requirements for [Living Type](reqs/2026/12/23/req-living-type.md) and [Voyage](reqs/2026/12/23/req-voyage.md), and the [design folder](../design/).
