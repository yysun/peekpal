# Usage history plan

[Requirements](../../../../reqs/2026/12/23/req-usage-history.md) · [E2E checks](../../../../tests/test-usage-history.md) · Git base `0dcbe33`

## Evidence from real chat files

- 255 Claude files, 902 MB, read and parsed in 1.6 s. About 230 MB of chat files changed in the last day.
- 6,105 Codex files. Older ones are compressed as `.jsonl.zst`, including all 75 archived ones. 704 are eligible main chats, holding 5,543 turns and 6.8 GB unpacked, and take 13 s to read. The largest is 475 MB. Checking every header takes 2 s.
- 758 more main Codex chats, May to September 2026, record no creator, so the existing ownership check refuses them. Others come from other Codex apps, subagents or older formats.
- 1,454 Claude replies and 1,904 user rows appear in two files. Every copy keeps its id and timestamp. 65 Codex turns also repeat. Claude chats hold 11,839 same-time ties, so order needs `at`, then `id`.

## Decisions

1. **Skip unchanged files, reread changed ones whole.** Identity, size and modified time decide, and refused files are remembered too. Resuming at a byte offset would also need the open turn, running tools, current folder and last reply saved per chat. Compressed chats are unpacked in memory with Node's zstd, so `engines` rises from 22.13 to 22.15. A chat that turns from `.jsonl` into `.jsonl.zst` or moves to the archive repeats its ids and adds nothing.
2. **One event table, not turn totals.** `events(id, app, chat, turn, event, at, source, data)` with `UNIQUE(app, event, source)`. Rows are the live events without derived numbers. Totals, cost, project grouping and an unrecorded end are computed when read. `files` remembers what was read. Each chat commits in one transaction with its `files` row.
3. **Ids from the apps.** Turn: prompt `uuid`, else the first reply's id for a Claude turn without a prompt, or the Codex `turn_id`. Reply: `message.id`, or Codex turn plus cumulative total. Tool: tool id. Copies therefore collide and are ignored.
4. **An unknown end is not saved.** A copied chat can stop mid-turn while the original finishes. Saving `unknown` could hide the real end. The report counts such a turn up to its last event.
5. **One parser.** `src/activity.js` gains a history mode, so live and saved activity cannot drift apart. Live output is unchanged.
6. **Facts for cost.** Speed, region and one-hour cache writes are saved. The multiplier moves to `src/pricing.js`.
7. **Project grouping in the report.** The nearest parent folder that has `.git` now, else the folder itself. The raw folder is saved.
8. **Store location.** `usage.sqlite` in `~/.peekpal`, or `PEEKPAL_HOME`, owner-only. The older Mac app already uses that folder for `story-*.json`, which stay untouched.
9. **The server supplies history, the viewer replays it.** `GET /history?since=<ISO time>` on the same port, with the same key and header checks, returns `{since, stale, skipped, events}` as JSON. Events have the live shape. Totals cover the whole turn, but only events later than `since` are returned, so nothing already watched repeats. Projects are chosen by the live folder rule. At most the latest 50,000 events are sent, and `skipped` counts the rest. `/stories` is unchanged. The operator set this split.
10. **Export in a child process.** `serve` runs `peekpal export` as a child at startup and before each history answer. A request never relies on an export that was already running when it arrived, because that run may have passed a chat that changed since. It waits for one follow-up run, shared by every request that is waiting. SQLite waits for a busy store. If export fails, the answer comes from what is saved, with `stale: true`.
11. **Two activity views, no handover.** Living Type connects to live first and feeds a hidden live view throughout. It then asks for history and plays it in a second view, skipping any event the live view has already received when its turn to play comes (same app, event, time and tool or outcome). At the end it swaps views. Open turns, numbering and new work during playback therefore need no merging and no second request.
12. **Living Type owns time.** While live is on screen and connected it saves the time per project in `user://` every few seconds. After a `stale` answer or a failed request it keeps the old time and says history is incomplete, until a complete answer arrives. A gap under a minute is not replayed. The automatic start is at most a week back. Quiet gaps shrink and the whole playback fits 90 s. Above 900 events it plays finished turns only. Clickable controls, with keys, go back an hour, a day or a week, pause, move through the replay and skip to live. The operator asked for them after finding the keys alone too hidden.
13. **Stories are kept by `serve`.** Table `stories(project, at, markdown)`, store version 2. Opening a version 1 store upgrades it in place and keeps its events. Older PeekPal code then refuses the store, but no release has it. The last story also seeds the next update, so unchanged passages keep their words. Stories are kept until the store is deleted.
14. **Replay shows the newest story that is due.** Several can pass while one is being written. Each gets 6 s before the replay is squeezed to its limit.

## Risks

- A log format change gives missing rows. The unread count and turns without tokens show it.
- Counts leave out subagents, as live activity does, so cost reads low.
- If the parser is corrected later, saved rows are not. Delete the store and export again during the trial.

## Phased Tasks

### 1. Chat history becomes facts

- [x] `src/session-files.js`, `src/read-story-chats.js`: read compressed chats, list all history and check Codex ownership without a project or age limit, keeping live defaults.
- [x] `src/activity.js`, `src/pricing.js`: history mode and raw cost facts. Existing activity and pricing tests pass unedited.

### 2. The store and commands work

- [x] `src/usage-store.js`: private store and incremental export. `src/usage-report.js`: grouping and text output.
- [x] `bin/peekpal.js`: `export` and `report`.
- [x] `test/usage.test.js`: incremental runs, copies, truncated copies, moves, deletion, failed reads, mixed accounts, compressed and archived chats, refused chats, unrecorded ends, two exports at once, privacy, permissions, unread rows, report numbers, and rebuilding the live sequence.

### 3. The server returns history

- [x] `src/activity.js`, `src/usage-store.js`, `src/usage-history.js`: rebuild live-shaped events from stored rows for a project and start time.
- [x] `src/stream.js`, `bin/peekpal.js`: `/history`, export child at startup and on request, stopped with the server.
- [x] Tests: rebuilt events equal the live ones, start time inside a turn, project selection, failed export, a chat that changes after the running export has read it, bad or missing time, wrong key, deleted chats.

### 4. Living Type replays it

- [x] `godot/story_client.gd`: request history. `godot/activity.gd`, `godot/main.gd`: last visit, playback, going back, skipping, and a label for the past.
- [x] `godot/replay-e2e.mjs`: a second visit replays missed work once while another turn runs throughout, then goes live with one active turn.

### 5. Proven and documented

- [x] Compare a real export into an isolated store with an independent count.
- [x] Run Living Type against a replay of real saved activity and look at it.
- [x] `README.md` and `godot/README.md`: commands, contents and limits.

## Evidence

- Real export into an isolated store: 960 chats and 343,648 events, 131 MB, in 38 s. A second run took 0.26 s and read nothing.
- An independent count of the same files found the same 5,544 Codex turns, and equal tokens for every Codex reply present in both. 39 Codex rows that only repeat the previous total are left out on purpose. 36 of 29,512 Claude replies and 40 of 33,366 tools belong to no recognizable turn, as in live activity.
- 53 of 53 unit tests, 5 of 5 terminal E2E cases and both Living Type checks passed on Node 22.23.4 and Godot 4.8.
- Rendered with this project's real history. The top line restarted its letter animation on every replayed event and could not be read. Fixed in `godot/activity.gd`.
- Added on the operator's request during the build: `npm run dev`, which restarts the server when source or prompt files change. Checked on a copy: it restarted after a source edit and a prompt edit, and left no key file.
- After the first code review: one odd row no longer costs its whole chat, a cut-off compressed file waits instead of passing for complete, and a chat forked in the middle of a turn keeps the rest of that turn. Each has a test. 55 of 55 unit tests, 5 of 5 terminal cases and the replay check passed, the last three times without a window.
- The operator saw columns overlap after a story grew from three to four. Text kept its first size and place. Fixed in `godot/main.gd` and checked in pictures for three, four and two columns.
- Replay controls were clicked with real mouse events on this project's saved history: go back, pause, move both ways, play and live.
- One replay run got no usable history and gave no reason. It did not happen again in 400 client requests or 669 server requests. Both sides now report why.
- It then happened again with a reason: the history connection was refused while live worked. Living Type now tries six times. Checked against a server that starts late and one that never starts.
- The second code review found that a shorter replay after a longer one ran straight to its end. Fixed in `godot/controls.gd`. The replay check now plays the shorter one second.
- The third code review found that the note "No story was saved from this time" stayed up after going live. Going live now shows the live story or clears the title. The replay check runs with and without saved stories.
- The operator added `npm run dev:godot`, which restarts the viewer when a file in `godot/` is saved. Tried on a copy with a stand-in for Godot: quick saves cause one restart, cache and import files none, a closed window waits for the next save, and Ctrl+C stops both.
- Stories: 57 of 57 unit tests and 6 of 6 terminal cases passed. The live title and a replayed story were checked in pictures.
