# Docs index

Code is the truth for behavior. Dated records under `reqs/`, `plans/` and `done/`, and the specs in `tests/`, are history: confirm their rules against the code and the living docs below.

The repository holds two separate products that share no code: the macOS and Windows skill, and the server with its CLI and clients. A change wanted in both is made in both. `skill-tests/parity.test.mjs` compares their prices and story prompt.

## Both

| Area | Covers | Living doc | Status |
|---|---|---|---|
| Overview | What PeekPal is, the four views, skill installation, first use, privacy | [README](../README.md), [简体中文](../README.zh-CN.md) | current |

## Skill · `skills/peekpal/`, `skill-tests/`

| Area | Covers | Living doc | Status |
|---|---|---|---|
| Use | Switching views, installation, exact workspace, which chats count, commit effects, replay, usage · `SKILL.md`, `scripts/live.mjs`, `scripts/runtime.mjs`, `inventory.cs` | [Skill](../docs/skill.md) | current |
| Local headlines | Optional Ollama stories from Codex chats, what is sent, storage per project and account · `common/ollama.gd`, `common/story*.gd` | [Local headlines](../docs/skill.md#local-headlines) | current |
| Development | Direct editing without a build, shared scripts in `common/`, demo, view check, tests | [Development](../docs/skill.md#development) | current |

## Server and CLI · `server/`

| Area | Covers | Living doc | Status |
|---|---|---|---|
| Setup and demo | Demo, watching a project, automatic replay, troubleshooting | [Terminal setup](../docs/terminal.md) | current |
| Commands and settings | `serve`, `watch`, `prompt`, dev and test commands, ports, credentials · `bin/`, `src/viewer.js`, `e2e/`, root `package.json` | [Terminal](../docs/reference.md#terminal-and-development), [server settings](../docs/reference.md#usage-history), [prompt and tests](../docs/reference.md#saved-prompt) | current |
| Chat sources | Which Claude Code and Codex chats count, and what is skipped · `src/claude-chats.js`, `src/read-story-chats.js`, `src/session-files.js`, `src/archive.js`, `src/history.js`, `src/conversation.js` | [Which chats count](../docs/reference.md#which-chats-count) | current |
| Stories | When the model runs, how stories merge, Ollama · `src/ollama-story.js`, `src/story-updates.js`, `src/story-prompt.js`, `src/session-wakeup.js`, `src/project-evidence.js`, `prompts/` | [How narration starts](../docs/reference.md#how-narration-starts) | current |
| Stream and live activity | `/stories`, event fields, privacy, cost estimates · `src/stream.js`, `src/activity.js`, `src/git-totals.js`, `src/pricing.js` | [Story stream](../docs/reference.md#story-stream) | current |
| Usage history | `export`, `report`, `/history`, the SQLite store · `src/usage-*.js` | [Usage history](../docs/reference.md#usage-history) | current |

## Server clients · `clients/`

The four viewers link to the scripts they share in `clients/shared/`. `clients/dev.mjs` restarts one of them on save. The skill's own tools are `skill-tests/dev.mjs` and `skill-tests/show.mjs`. Both `dev.mjs` files restart through `tools/restart.mjs`.

| Area | Covers | Living doc | Status |
|---|---|---|---|
| Living Type | Text viewer, replay, restart on save · `living-type/` | [Living Type](../clients/living-type/README.md) | current |
| Voyage | Space flight viewer, camera, event effects, ship speed · `voyage/` | [Voyage](../clients/voyage/README.md) | current |
| Kart | Race viewer, cubes and labels, cups, car speed · `kart/` | [Kart](../clients/kart/README.md) | current |
| Plane | Flight viewer, the Earth and its route, trails, balloons, plane speed · `plane/` | [Plane](../clients/plane/README.md) | current |

## Older paths

Dated records keep the paths of their time. The re-org of 24 December 2026 moved them:

| In the records | Now |
|---|---|
| `bin/`, `src/`, `prompts/`, `test/`, `e2e/`, `fixtures/` | `server/` |
| `godot/`, `godot-space/`, `godot-kart/`, `godot-plane/` | `clients/living-type/`, `clients/voyage/`, `clients/kart/`, `clients/plane/` |
| `godot-views/`, `godot-common/`, `scripts/build-skill.sh` | `skills/peekpal/`, edited directly |
| Live activity, story stream and usage history in the README | [Reference](../docs/reference.md) |

## Not yet covered

- **ChatGPT-hosted chats:** why the integration was removed, and what to prove before trying again. See the [trial record](done/2026/12/23/chatgpt-trial.md).
- **Product principles:** one project per screen, all workstreams visible, settled text stays still. See the [live project stories requirements](reqs/2026/12/16/req-live-project-stories.md), partly superseded.
- **Internal design decisions:** the separate activity reader, turn rules, export in a child process. See the [live activity plan](plans/2026/12/23/plan-live-activity.md) and [usage history plan](plans/2026/12/23/plan-usage-history.md).
- **Usage history trial:** when to keep or drop the feature. See the [usage history requirements](reqs/2026/12/23/req-usage-history.md).
- **Visual design:** why the viewers look as they do, and which looks were tried and dropped. See the reconstructed requirements for [Living Type](reqs/2026/12/23/req-living-type.md) and [Voyage](reqs/2026/12/23/req-voyage.md), and the [design folder](../design/).
