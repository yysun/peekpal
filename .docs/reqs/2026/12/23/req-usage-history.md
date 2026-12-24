# Usage history in a local store

Superseded on 24 December 2026: the server and CLI described here were removed. The skill reads the chats itself. Usage reports and saved history have no replacement.

23 December 2026 · Story `usage-history`

PeekPal forgets all activity when the server stops. The operator cannot see where tokens, time and estimated cost went across projects and weeks, and a viewer such as Living Type has nothing to replay. Chats can also be archived or deleted. The operator asked for an incremental export to a local SQLite store, and confirmed that they want Living Type to replay it.

## Acceptance

- [x] **Export.** One command saves activity from all available main Claude Code and Codex Desktop chats, including compressed and archived Codex chats, for every project. It uses no model and no network.
- [x] **Incremental.** A second run with no new activity reads no chat again and adds nothing. A run after new activity adds only what is new. An interrupted run or a chat that disappears midway leaves no partial chat, and the next run catches up.
- [x] **No double counting.** Resumed, copied, moved or replaced chats count each turn, reply and tool once. Saved history stays after a chat file is deleted.
- [x] **Report.** One command shows turns, time, tools, failures, tokens and estimated cost by project and by week, and replies, tokens and cost by model. Cost uses today's price list for all history. Missing prices are visible, never shown as free.
- [x] **History by start time.** `serve` returns this project's saved activity since a time the viewer gives, up to now, with correct running totals for turns already under way at that time, including work done while `serve` was off and chats whose files are gone. It needs the same key as the live stream. The live stream does not change.
- [x] **Replay in Living Type.** On connecting, Living Type plays what happened since live activity was last on screen, then goes live without losing or repeating activity, even if a turn runs throughout. Playback takes at most 90 seconds. When there is too much to read, it shows finished turns only and says so. A first visit goes straight to live. Visible controls let the viewer go back to an earlier start, pause, move through the replay and skip to live at any time. The screen says when it shows the past. Speed, gaps, last visit and choices belong to Living Type, not the server.
- [x] **Faithful.** The store keeps every fact needed to rebuild the live turn, tool and reply events in order with their times, durations, outcomes and running totals. A check compares a rebuilt sequence with the live one.
- [x] **Stories.** `serve` saves each story it publishes for its project. After a restart it shows the last one and continues from it. History includes the story on screen at the start time and every later one, and replay shows the story from that time or says that none was saved. A failed save does not stop live stories. The operator chose this after a restart left the screen empty.
- [x] **Live title.** While Claude or Codex is working, light crosses the story title. It rests when idle and during a replay. The operator asked for this.
- [x] **Privacy.** The store is readable only by its owner. It holds project folders, chat file paths, ids, model names, fixed kinds and numbers. Beyond the stories PeekPal wrote, it holds no text: no prompt, reply, reasoning, command, tool name or tool output.
- [x] **Visible gaps.** Export reports rows and chats it could not read, and main Codex chats it refused for lacking the creator identity the existing check needs. The report counts turns without token data, so a changed log format does not pass unnoticed.
- [x] **Existing behaviour.** Stories, live events and `watch` do not change. `serve` does no export work in its own process. If the store fails, stories and live activity keep working.

## Constraints

`export` and `report` run by hand. `serve` also exports when it starts and when a viewer asks for history. No new dependencies. Existing file checks and the refusal of mixed Codex accounts in one project stay. Costs are comparisons, not bills.

## Non-goals

Saving or replaying Git changes, a replay command, message text, subagent activity, filters, exports to other formats, and scheduled runs. Stories from before they were saved, and Git changes, are not in the chat files and cannot be recovered.

## Trial

Drop the feature after two weeks, on 6 January 2027, if the report has changed no decision and replay has not been used. The store can be deleted and rebuilt, except for chats whose files are gone. A chat deleted before any export is not recoverable.

Builds on [live activity](req-live-activity.md), and replaces its "no saved state" limit. Changes the [README](../../../../../README.md). Supersedes nothing. No blocking questions.
