# PeekPal reference

[PeekPal skill](../README.md) · [Terminal setup and demo](terminal.md)

## PeekPal skill

[PeekPal](skill.md) runs independently of the CLI. Invoke `$peekpal` in Codex or `/peekpal` in Claude Code, in the target workspace on macOS. Add `plane`, `voyage`, `kart` or `live-type` to select a view or use the picker without leaving replay. The installed launcher opens or focuses one window per physical workspace, Codex home and `CLAUDE_CONFIG_DIR`. Close it to stop. First use may need network access for verified Godot 4.8 setup. Retry after a failed download or permission error. The viewer reads local session logs directly and keeps filtered progress and activity for manual replay in memory, with the last day’s messages for optional stories. Chats from two Codex accounts changed within a day pause Codex, live and in replay. Claude Code chats continue. Chats of an account used earlier stay out.

The skill defaults to direct progress. A fresh `$peekpal --ollama` launch requests local `gemma4:e4b`. The [model dropdown](skill.md#local-headlines) can change or stop local narration in the current window. Godot sends recent project requests, assistant progress and answers, activity counts, the current story and an initial README excerpt directly to local Ollama on port 11434. Stories read this workspace’s Codex and Claude Code chats. It shares the server’s story prompt and update rules. When enabled, the skill saves the latest story for this project and Codex account in a private JSON file under `~/.peekpal/skills/`. If no usable file exists, it reads the server’s project story once in read-only mode. That fallback may include other accounts or agents. The skill never creates or writes SQLite. Set `PEEKPAL_HOME` to change the storage root. No PeekPal server is required. The launcher needs Node.js 18 or later.

### Windows x64 preview

All four views, replay, commit effects and narration are included, but **PeekPal has not been tested on a Windows PC yet**.

- **Requirements:** 64-bit Windows 10 or 11 and [Node.js](https://nodejs.org/) 18 or later, with the project and agent folders on a local drive. Commit effects also need [Git for Windows](https://git-scm.com/download/win). WSL and network drives are not supported.
- **Godot:** the first launch downloads about 70 MB, verifies it and keeps it in `%LOCALAPPDATA%\PeekPal`, outside the skill. All projects share it.
- **Security software** may block Godot or the small helper that PeekPal builds to read session files. Without the helper the window opens but cannot read sessions.
- **OneDrive:** projects in it should open, but AI narration may miss their README.

See also the [Windows setup](skill.md#windows-x64).

## Terminal and development

The repository holds two separate products:

| Folder | Holds |
|---|---|
| `server/` | The CLI and server: `bin/`, `src/`, `prompts/`, and their `test/`, `e2e/` and `fixtures/` |
| `clients/` | Its four Godot viewers, `living-type`, `voyage`, `kart` and `plane`. `shared/` has the files they link to |
| `skills/peekpal/` | The [standalone skill](skill.md), with its own views. Its checks are in `skill-tests/` |

From the PeekPal repository, run `npm run serve` and `npm run watch` in separate terminals to follow work on PeekPal itself.

`watch` prints stories only. Add `-- --sse` to see every raw SSE frame including [live activity](#live-activity), `-- --json` for one JSON object per frame, or `-- --stories` for raw story frames only, as in `npm run --silent watch -- --sse`. [Living Type](../clients/living-type/README.md) shows the same stream as animated text. [Voyage](../clients/voyage/README.md) shows it as a space flight that leaves every story behind it. [Kart](../clients/kart/README.md) shows it as a race, and [Plane](../clients/plane/README.md) as a flight around the Earth.

When working on PeekPal itself, use `npm run dev` instead of `npm run serve`. It restarts the server when a file in `bin`, `src` or `prompts` changes. Living Type reconnects by itself. Start `watch` again after a restart.

For [work on the server’s viewers](../clients/living-type/README.md#restart-on-save), run `node clients/dev.mjs --path clients/living-type` in a second terminal, or name another folder in `clients/`. `npm run dev:godot` opens [the skill](skill.md#development) and needs no server. Saving viewer code, scenes, shaders or assets restarts only the viewer.

To watch a different project, follow the [project setup](terminal.md#watch-your-own-project).

Chat excerpts go only to Ollama at 127.0.0.1. Ctrl+C stops watching and cancels any active narration.

## Which chats count

- **Claude Code:** main chats under `~/.claude/projects`, or `CLAUDE_CONFIG_DIR`. Claude's working folder moves with every `cd`, so each turn belongs to the folder it started in. Subfolders of the project count. PeekPal keeps what you typed and what Claude replied. It skips tool payloads, thinking, notifications, summaries and subagents. Claude Code does not save every mid-task update as chat text, so expect a story when a turn finishes.
- **Codex Desktop:** chats whose workspace is exactly this folder. Worktrees and subdirectories are separate projects. Mixed creator identities for the project are refused. Chats hosted by ChatGPT are not shown live, in replay or in reports, even when they edit files here.

Both cover logs modified in the last 24 hours. A project worked on in both apps gets one story.

## How narration starts

Startup records a baseline of recent chat files by name and metadata and makes no model calls. PeekPal coalesces file notifications for 400 ms, then looks for new, replaced or resized chat files. A 15-second fallback scan catches missed notifications.

The server then reads the changed chats. If no one said anything new in this project, it stops there. Tool activity alone never calls the model. Otherwise it sends new messages and turn outcomes to Ollama. PeekPal allows one run at a time, at least 20 seconds between model calls, and a two-minute limit. It folds changes received during a run into one pending candidate.

The model decides whether the news is worth telling and fills in a headline and one or two workstreams. Code merges them into the last story, so other workstreams keep their exact words. The screen holds four. A fifth replaces the earliest one that did not just change. The first story also uses the README for its one-line introduction.

A small local model can misread a chat. Check the chat before acting on a story.

`serve` prints a timing line per model call with token counts. The line contains no message text.

## Story stream

The authenticated `/stories` endpoint sends an initial `snapshot` with a `story` field once a story is available. A `story.updated` event carries `markdown` and the local `sourceRevision` of its filesystem candidate. Reconnecting returns the last published story. So does restarting `serve`, which continues from the last story it saved for the project. Live activity uses the same connection. `id` counts every event, and missed events are not replayed.

### Live activity

Activity comes straight from the chat files, usually within a second of the app saving it. It uses no model.

| Event | When | Fields besides `session`, `turn`, `app` and `at` |
|---|---|---|
| `turn.started` | Claude or Codex starts working | |
| `user.followup` | Codex receives another user message during a live turn | No additional fields or message text |
| `tool.started` | Claude starts a tool | `tool`, `kind` |
| `tool.finished` | A tool ends | `tool`, `kind`, `ok`, `durationMs` or null |
| `model.replied` | The model finishes one reply | `model`, `tokens`, `costUsd`, `total` |
| `turn.finished` | The turn ends | `outcome`, `total` |
| `git.changed` | On a new commit in a linked worktree or when local changes are detected at turn end | only `commits`, `committed`, `uncommitted`, `untracked` |

- **Ids:** `session`, `turn` and `tool` are numbers made up by this server run. `tool` counts within its turn. A finished turn closes any tool still running in it. After a chat file is replaced, its open turn can continue under a new number without a `turn.started`.
- **`kind`:** `command`, `edit`, `read`, `search`, `web`, `agent` or `tool`.
- **`outcome`:** `completed`, `interrupted`, `stopped` (an error or limit) or `unknown` (a new turn began without a recorded end, or the chat file was replaced).
- **`total`:** the turn so far, as `elapsedMs`, `tools` (`finished`, `failed`), `tokens` and `costUsd`.
- **`tokens`:** `input`, `cacheRead`, `cacheWrite`, `output` and `thinking`. Input leaves out both cache counts. Output includes thinking. `thinking` is null when the app did not record it.
- **Git:** `committed` and `uncommitted` hold `files`, `added` and `deleted` lines. `untracked` counts new files, or is null when there are too many to list. Every two seconds the server checks the tips of all worktrees in the same local repository, including detached worktrees. Existing history and branch switches set baselines. Commits already present in another watched worktree count once. Only the selected project contributes uncommitted and untracked changes. A linked worktree’s commits can trigger activity without a local turn or a narration request.
- **Joining late:** while a turn is active, `snapshot` also has `active`, a list of turns with `startedAt`, `model`, `running` tools and `total`. A turn silent for 15 minutes drops off until its chat changes again.

Activity never contains messages, reasoning, commands, file names, paths, commit messages or tool names.

**`costUsd` is an estimate, not a bill.** It applies the public API prices in [server/src/pricing.js](../server/src/pricing.js), last checked on 23 December 2026. Subscription plans charge differently. It leaves out subagents, web search fees and Codex fast mode, which Codex does not record. A model missing from the list gives null, and so does the total of any turn that used it.

Codex saves a tool only once it finishes, so it has no `tool.started`. A Claude turn opened by a slash command starts at the first reply, and any Claude turn ends at the first saved part of its last reply, so `elapsedMs` can be a few seconds short. If the server starts more than 64 MiB into a turn, the rest of that turn is not reported.

## Usage history

```sh
npm run --silent export
npm run --silent report
```

`export` saves the activity of every project's Claude Code and Codex Desktop chats to `~/.peekpal/usage.sqlite`, including compressed and archived Codex chats. It skips chats that have not changed and adds only new events. The first run can take a minute. `report` shows turns, time, tools, failures, tokens and estimated cost by project and week, and tokens and cost by model. Set `PEEKPAL_HOME` to use another folder.

- **What is saved:** project folders, chat file paths, ids, model names, tool kinds, times and counts, plus every story `serve` writes. Stories are a model's summaries of your chats, so treat the file as private. It holds no chat messages, commands or tool names. Only you can read the file. Deleting it is safe, but stories, and chats whose files are gone, cannot be saved again.
- **Deleted chats** stay in the history if they were saved first. `serve` also saves when it starts and when a viewer asks for history.
- **Left out:** subagents, and Codex chats that do not record who created them. `export` counts the second group.
- **Time** runs from the start to the end of each turn, including waiting for you. Turns can overlap.

`serve` answers `GET /history?since=2026-12-23T10:00:00Z` with this project's saved events later than that UTC time, as `{since, stale, story, skipped, events}`. It needs the same key as `/stories`. Events look like [live activity](#live-activity), with totals for the whole turn. Their `session`, `turn` and `tool` numbers hold only within one answer. `stale` means the latest export failed. `skipped` counts older events left out above 50,000. `story` is the one on screen at that time, or null. Later ones are `story.updated` events with `at` and `markdown`. Git changes and follow-up cues are live only on the server.

The server listens on 127.0.0.1 port 4321 by default. Set `PEEKPAL_PORT` in both terminals to use another port. Set `PEEKPAL_OLLAMA_PORT` if Ollama does not use 11434. The CLI finds the per-run credential in an owner-only temporary file for the project and port. Treat the stories and redirected copies as private.

## Saved prompt

PeekPal's own model uses [a shorter prompt](../server/prompts/local-update.md). Run `npm run --silent prompt` to print [the reusable project update prompt](../server/prompts/project-update.md). In a Codex chat with project and chat-history access, the prompt asks Codex to inspect the sources directly.

Run `npm test` for the reader and story tests. Run `PEEKPAL_PORT=24321 npm run test:server` for the isolated watcher, fallback, and SSE tests.

## Early design prototype

Open [PeekPal Monitor](../design/PeekPal-Monitor.html) in a browser. Press **Space** to pause or resume and **F** for full screen where supported. The demo replays a scripted example offline. It reads no sessions and makes no model calls.

[Live project stories requirements](../.docs/reqs/2026/12/16/req-live-project-stories.md) cover the intended live behavior and acceptance scenarios.

## Design history

The [design folder](../design/) includes the standalone prototype, earlier mockups and their prompts. Explore [visual styles](../design/live-project-stories.html), [story angles](../design/peekpal-illustrated-stories.html) and [all streams together](../design/peekpal-all-streams.html).
