# PeekPal

Follow recent Codex Desktop sessions for one project from the terminal. The local server reads recorded activity and sends server-sent events (SSE). The separate second-monitor design still uses a scripted replay.

## See your own Codex events

Use Node.js 22.13+ with built-in SQLite on macOS. Tested with Node 22.23.4. No install or API key is needed. Node 22 may print an experimental SQLite warning on stderr.

From this checkout, start the foreground reader in one terminal.

```sh
npm run serve
```

In another terminal in the **same directory**, choose a view.

```sh
npm run watch                # readable updates
npm run --silent watch -- --sse   # exact id, event and data lines
npm run --silent watch -- --json  # one JSON object per frame
```

### Choose a project to track

The directory where you start PeekPal selects the project. There is no registration step or saved project list. To switch projects, stop the current server with Ctrl+C. Open two terminals in the new project's root, set the path to your PeekPal checkout in each, and run one command per terminal.

```sh
# Terminal 1
node /absolute/path/to/peekpal/bin/peekpal.js serve

# Terminal 2
node /absolute/path/to/peekpal/bin/peekpal.js watch --sse
```

The working directory must match the session's recorded project exactly. A separate worktree or subdirectory counts as a different project. If the snapshot is empty, check where you opened the Codex chat and whether it had activity in the last 24 hours.

**Starting serve grants local read access for this run.** Ctrl+C in a viewer detaches it. Ctrl+C in the server stops observation for its viewers. If a connection closes, restart the server if necessary and run watch again for a fresh snapshot.

The server listens on 127.0.0.1 port 4321 by default. To leave an existing server running, choose a free port and run `export PEEKPAL_PORT=24321` in both new terminals before starting serve and watch. Only local clients with the random per-run credential can read `GET /events`. The CLI finds it in an owner-only temporary file specific to the project and port. Normal shutdown removes it. After a forced kill, the next server for that project and port replaces it. No browser access is enabled.

## Reading the stream

Every client gets a `snapshot` of current sessions. Each `update` replaces only the listed sessions and drops IDs in `removed`. Frame revisions and numeric session labels are local to the server run. No changes means no frames. The JSON mode wraps each event as `{id, event, data}`. Both modes share one poller.

- `state` is active, ended, interrupted or unknown. An open turn goes unknown after 30 seconds without recognized activity. A turn ending does not establish success. A quiet chat cannot establish that Codex needs input.
- `updatedAt` is the last recognized activity. `progress` and `answer` contain the latest eligible assistant commentary and completed answer in this turn. A null value means unavailable. `withheld` names filtered fields. `partial` flags a gap in the history.
- `commands` and `edits` count observed operations in this turn. Completed and failed `FileChange` items count once by ID, including when a paired patch reports the same operation. Declined and pending changes do not count. `tokens` is a cumulative session count when available. Repeated totals do not add up.
- `files` counts recorded entries in successful `FileChange` items. Adding two files in one operation and updating one again gives two passed edits, two added entries, one updated entry, zero deleted entries and two distinct paths. Moves count as updates under their recorded path. All file counts reset each turn. The feed omits patch contents and paths. Shell writes and legacy patches without a matching structured item can leave file counts at zero even when files changed.
- `loading` counts files catching up. `unavailable` counts eligible index entries without usable current evidence. The reader polls about two seconds after each pass and reads up to 8 MiB per file and 32 MiB per pass. Very large histories can take several passes. Records over 2 MiB can leave gaps.

## Privacy and coverage

The reader queries the local `~/.codex/state_5.sqlite` index read-only and follows matching plain JSONL files under `~/.codex/sessions`. It requires one recorded Desktop creator pair and checks the archive and project again before publishing. It covers top-level interactive Desktop chats with both index recency and recognized activity within 24 hours. Archived, automated, spawned, older and cloud-only work can be absent. The format is version-specific. A changed identity or unavailable index stops the server. Check Codex Desktop and the selected project before restarting. Local archive ownership cannot verify the current ChatGPT login. Stop before changing accounts.

No hooks, model calls or transcript store. Raw records pass through memory. The feed excludes user messages, reasoning and command payloads. It withholds entire assistant excerpts with recognized sensitive material, links, code fences or other unsafe content. Filtering can miss sensitive prose and omit useful answers. Treat both terminal output and any redirected copies as private. Check the original Codex chat for decisions and exact results.

Run `npm test` for isolated reader and stream tests. Run `PEEKPAL_PORT=24321 npm run test:e2e` to exercise the CLI with a temporary archive on a separate free port.

## Try the design

Open [PeekPal Monitor](design/PeekPal-Monitor.html) in a browser. Press **Space** to pause or resume and **F** for full screen where supported. The demo replays a scripted example offline. It reads no sessions and makes no model calls.

[Live project stories requirements](.docs/reqs/2026/12/16/req-live-project-stories.md) cover the intended live behavior and acceptance scenarios.

## Design direction

**Midnight · The big picture** shows all current streams together on one project screen. The example uses four streams. Their names and number should follow the goals that emerge from the sessions.

The [design folder](design/) includes the standalone prototype, earlier mockups and their prompts. The three embedded previews preserve the design exploration in order.

1. [Visual styles](design/live-project-stories.html)
2. [Story angles](design/peekpal-illustrated-stories.html)
3. [All streams together](design/peekpal-all-streams.html)
