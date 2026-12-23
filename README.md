# PeekPal

PeekPal watches for local Codex Desktop session changes and publishes a project story over server-sent events (SSE). The separate second-monitor design still uses a scripted replay.

## Start PeekPal

Use Node.js 22.13+ on macOS and sign in to the Codex CLI with ChatGPT. Run these in two terminals in the same project directory.

```sh
npm run serve
npm run watch
```

Use `npm run --silent watch -- --stories` to see the raw story SSE frames or `npm run --silent watch -- --json` for one JSON object per frame.

For a different project, start PeekPal from that project's root with `node /absolute/path/to/peekpal/bin/peekpal.js serve`. Start the viewer the same way with `watch` in the second terminal. Workspace matching is exact, including worktrees and subdirectories.

Starting `serve` authorizes foreground narration through your existing Codex allowance. Its read-only tools can return recent project chat excerpts, Git changes, and project documents to Codex. Ctrl+C stops watching and cancels any active narration.

## How narration starts

Startup records a baseline of recently modified JSONL files by name and metadata. It makes zero model calls. PeekPal coalesces Codex WAL and JSONL notifications for 400 ms, then looks for new or replaced session files or a change in file size. A 15-second fallback scan catches missed notifications. WAL writes alone cause a check, and an unchanged scan starts no narration.

A changed session log can start one ephemeral `codex exec` run. When the runner is free, it starts after the filesystem refresh. PeekPal allows one run at a time, at least 20 seconds between starts, and a 60-second timeout. It folds changes received during a run into one pending candidate.

Codex starts with new chat excerpts and turn outcomes. It can request earlier messages for context. When a claim needs independent verification, Codex can request Git status and a document index or go straight to specific patches and documents. The first read opens no repository files. The last published update supplies context for workstreams without new activity. The chat tool checks each log's project, Desktop source, and creator metadata. The foreground server opens neither SQLite nor JSONL contents. Use the login that owns those chats, and restart PeekPal when switching accounts.

A candidate change can be routine progress or activity in another project. Codex decides whether the scoped evidence warrants a story. The last published story stays visible through skipped candidates and failed runs. The reader considers logs modified in the last 24 hours, returns bounded excerpts, and refuses mixed creator identities for the project.

`serve` prints a timing line per completed CLI attempt with login and execution times, tool timings and result sizes, and the turn completion time when Codex reports it. The line contains no message or document text.

## Story stream

The authenticated `/stories` endpoint sends an initial `snapshot` with a `story` field once a story is available. A `story.updated` event carries `markdown` and the local `sourceRevision` of its filesystem candidate. Reconnecting returns the last published story. The stream carries stories only.

The server listens on 127.0.0.1 port 4321 by default. Set `PEEKPAL_PORT` in both terminals to use another port. The CLI finds the per-run credential in an owner-only temporary file for the project and port. Treat the stories and redirected copies as private.

## Saved prompt

Run `npm run --silent prompt` to print [the reusable project update prompt](prompts/project-update.md). In a Codex chat with project and chat-history access, the prompt asks Codex to inspect the sources directly.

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
