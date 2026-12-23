# PeekPal

PeekPal watches local Claude Code and Codex Desktop chats, writes a short project story with a model on your Mac, and publishes it over server-sent events (SSE). The separate second-monitor design still uses a scripted replay.

## Start PeekPal

Use Node.js 22.13+ on macOS with [Ollama](https://ollama.com) running and `gemma4:e4b` installed (`ollama pull gemma4:e4b`). Run these in two terminals in the same project directory.

```sh
npm run serve
npm run watch
```

Use `npm run --silent watch -- --stories` to see the raw story SSE frames or `npm run --silent watch -- --json` for one JSON object per frame. [Living Type](godot/README.md) shows the same stream as animated text.

For a different project, start PeekPal from that project's root with `node /absolute/path/to/peekpal/bin/peekpal.js serve`. Start the viewer the same way with `watch` in the second terminal.

Chat excerpts go only to Ollama at 127.0.0.1. Ctrl+C stops watching and cancels any active narration.

## Which chats count

- **Claude Code:** main chats under `~/.claude/projects`, or `CLAUDE_CONFIG_DIR`. Claude's working folder moves with every `cd`, so each turn belongs to the folder it started in. Subfolders of the project count. PeekPal keeps what you typed and what Claude replied. It skips tool payloads, thinking, notifications, summaries and subagents. Claude Code does not save every mid-task update as chat text, so expect a story when a turn finishes.
- **Codex Desktop:** chats whose workspace is exactly this folder. Worktrees and subdirectories are separate projects. Mixed creator identities for the project are refused.

Both cover logs modified in the last 24 hours. A project worked on in both apps gets one story.

## How narration starts

Startup records a baseline of recent chat files by name and metadata and makes no model calls. PeekPal coalesces file notifications for 400 ms, then looks for new, replaced or resized chat files. A 15-second fallback scan catches missed notifications.

The server then reads the changed chats. If no one said anything new in this project, it stops there. Tool activity alone never calls the model. Otherwise it sends new messages and turn outcomes to Ollama. PeekPal allows one run at a time, at least 20 seconds between model calls, and a two-minute limit. It folds changes received during a run into one pending candidate.

The model decides whether the news is worth telling and fills in a headline and one or two workstreams. Code merges them into the last story, so other workstreams keep their exact words. The screen holds four. A fifth replaces the earliest one that did not just change. The first story also uses the README for its one-line introduction.

A small local model can misread a chat. Check the chat before acting on a story.

`serve` prints a timing line per model call with token counts. The line contains no message text.

## Story stream

The authenticated `/stories` endpoint sends an initial `snapshot` with a `story` field once a story is available. A `story.updated` event carries `markdown` and the local `sourceRevision` of its filesystem candidate. Reconnecting returns the last published story. The stream carries stories only.

The server listens on 127.0.0.1 port 4321 by default. Set `PEEKPAL_PORT` in both terminals to use another port. Set `PEEKPAL_OLLAMA_PORT` if Ollama does not use 11434. The CLI finds the per-run credential in an owner-only temporary file for the project and port. Treat the stories and redirected copies as private.

## Saved prompt

PeekPal's own model uses [a shorter prompt](prompts/local-update.md). Run `npm run --silent prompt` to print [the reusable project update prompt](prompts/project-update.md). In a Codex chat with project and chat-history access, the prompt asks Codex to inspect the sources directly.

Run `npm test` for the reader and story tests. Run `PEEKPAL_PORT=24321 npm run test:e2e` for the isolated watcher, fallback, and SSE tests.

## Try the design

Open [PeekPal Monitor](design/PeekPal-Monitor.html) in a browser. Press **Space** to pause or resume and **F** for full screen where supported. The demo replays a scripted example offline. It reads no sessions and makes no model calls.

[Live project stories requirements](.docs/reqs/2026/12/16/req-live-project-stories.md) cover the intended live behavior and acceptance scenarios.

## Design direction

**Midnight · The big picture** shows all current streams together on one project screen. The example uses four streams. Their names and number should follow the goals that emerge from the sessions.

The [design folder](design/) includes the standalone prototype, earlier mockups and their prompts. The three embedded previews preserve the design exploration in order.

1. [Visual styles](design/live-project-stories.html)
2. [Story angles](design/peekpal-illustrated-stories.html)
3. [All streams together](design/peekpal-all-streams.html)
