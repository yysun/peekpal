# Docs index

Code is the truth for behavior. Dated records under `reqs/`, `plans/` and `done/`, and the specs in `tests/`, are history: confirm their rules against the code and the living docs below. Records from before 25 December 2026 use older paths: `src/` and `bin/` are now under `server/`, `godot*/` under `clients/`, and `godot-views/` and `godot-common/` became `skills/peekpal/`.

| Area | Covers | Living doc | Status |
|---|---|---|---|
| Setup and first use | Demo, watching a project, replay keys, privacy, troubleshooting | [README](../README.md), [简体中文](../README.zh-CN.md) | current |
| Commands and settings | `serve`, `watch`, `prompt`, dev and test commands, ports, credentials · `server/bin/`, `server/src/viewer.js`, `package.json`, `server/e2e/` | [Terminal](../docs/reference.md#terminal-and-development), [server settings](../docs/reference.md#usage-history), [prompt and tests](../docs/reference.md#saved-prompt) | current |
| Chat sources | Which Claude Code and Codex chats count, and what is skipped · `server/src/claude-chats.js`, `server/src/read-story-chats.js`, `server/src/session-files.js`, `server/src/archive.js`, `server/src/history.js`, `server/src/conversation.js` | [Which chats count](../docs/reference.md#which-chats-count) | current |
| Stories | When the model runs, how stories merge, Ollama · `server/src/ollama-story.js`, `server/src/story-updates.js`, `server/src/story-prompt.js`, `server/src/session-wakeup.js`, `server/src/project-evidence.js`, `server/prompts/` | [How narration starts](../docs/reference.md#how-narration-starts) | current |
| Stream and live activity | `/stories`, event fields, privacy, cost estimates · `server/src/stream.js`, `server/src/activity.js`, `server/src/git-totals.js`, `server/src/pricing.js` | [Story stream](../docs/reference.md#story-stream) | current |
| Usage history | `export`, `report`, `/history`, the SQLite store · `server/src/usage-*.js` | [Usage history](../docs/reference.md#usage-history) | current |
| Living Type | Text viewer, replay, restart on save, shared viewer checks · `clients/living-type/` | [Living Type](../clients/living-type/README.md) | current |
| Voyage | Space flight viewer, camera, event effects, ship speed · `clients/voyage/` | [Voyage](../clients/voyage/README.md) | current |
| Kart | Race viewer, cubes and labels, cups, car speed · `clients/kart/` | [Kart](../clients/kart/README.md) | current |
| PeekPal skill | Installation, exact workspace, direct logs, four views, commit effects, optional local stories, per-account JSON storage, replay, usage · `skills/peekpal/`, `skill-tests/` | [Skill](../docs/skill.md) | current |
| Plane | Flight viewer, the Earth and its route, trails, balloons, plane speed · `clients/plane/` | [Plane](../clients/plane/README.md) | current |

## Not yet covered

- **ChatGPT-hosted chats:** why the integration was removed, and what to prove before trying again. See the [trial record](done/2026/12/23/chatgpt-trial.md).
- **Product principles:** one project per screen, all workstreams visible, settled text stays still. See the [live project stories requirements](reqs/2026/12/16/req-live-project-stories.md), partly superseded.
- **Internal design decisions:** the separate activity reader, turn rules, export in a child process. See the [live activity plan](plans/2026/12/23/plan-live-activity.md) and [usage history plan](plans/2026/12/23/plan-usage-history.md).
- **Usage history trial:** when to keep or drop the feature. See the [usage history requirements](reqs/2026/12/23/req-usage-history.md).
- **Visual design:** why the viewers look as they do, and which looks were tried and dropped. See the reconstructed requirements for [Living Type](reqs/2026/12/23/req-living-type.md) and [Voyage](reqs/2026/12/23/req-voyage.md), and the [design folder](../design/).
