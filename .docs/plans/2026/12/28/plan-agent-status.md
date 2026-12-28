# Plan: accurate agent status

Git base: `8fd8071`. Requirements: [req-agent-status](../../../../reqs/2026/12/28/req-agent-status.md). Scenarios: [test-agent-status](../../../../tests/test-agent-status.md).

## Facts from the logs

- A background launch is a tool result with `toolUseResult.status == "async_launched"` and an `agentId`. A resumed helper is a result with `resumedAgentId`.
- Every one of 208 helpers reported its end as a `queue-operation` / `enqueue` row that starts with `<task-notification>` and holds `<task-id>` and `<status>` (completed, failed, killed, stopped). Claude replied within a minute in 203 cases.
- Claude picks each report up once: as a `queued_command` attachment with `commandMode: task-notification`, or as a user row with origin `task-notification`. The counts match exactly (442 reports, 442 pickups). `remove` rows repeat the text and are ignored.
- About 2 of 350 waits leave the views without an event for over 15 minutes (longest 16.3). Such a turn leaves the line for about a minute and returns with the next event. Accepted, as a heartbeat would need the helper's own log.
- A usage limit is a synthetic assistant row with `isApiErrorMessage` and `error: "rate_limit"`.

## Event sequence of a helper

1. Launch: the tool that started it stays running. No `tool.finished` yet. The chat remembers the helper by agent id, with its tool id and label. `finish` does not forget it.
2. Each `model.replied` clears running tools in the reader and all views, as now.
3. Claude ends its reply with a live helper or an unread report: no `turn.finished`. Every live helper that is not in `running` is announced again with `tool.started`, kind `agent`. With only an unread report left, the line says "thinking".
4. Report (`enqueue`): one `tool.finished`, which counts it. The helper becomes an unread report, except after `stopped`, which Claude does not answer. A resting turn with nothing left then ends as interrupted. With no open turn (after a limit, an error or an interruption; 25 of 472 reports) the reader only updates its memory and sends no event. Claude's next reply opens a turn, as now.
5. Pickup: matched by `<task-id>` against the unread reports. Any other pickup changes nothing. The report is read. Claude's next `end_turn` finishes the turn, unless another helper runs or another report is unread.
6. A new prompt after 15 quiet minutes forgets live helpers and unread reports, so a lost one cannot hold later turns.

`announce` already repeats `running`, so a window opened during the wait shows the helper. `mac.gd` remembers live `agent` tools per turn and sends them after `turn.started` when a phone reconnects.

## Decisions

- **Hold the turn in the reader.** Every view, sound and phone follows without its own rule. Rejected: a new "finished, helpers running" event, which each consumer would have to learn.
- **A limit is a reason on the "stopped" outcome**, not a new outcome. Stunts, ship hits, web cues and older phones keep working.
- **A question says whether it blocks.** Claude waits for its form, Codex goes on. The flag is part of `question_event`, so every repeat has it.
- **New web words are negotiated.** Old relays reject unknown words. A relay announces `X-PeekPal-Status: 1`; until then the Mac sends the old words. A page asks for `activity=2`; pages asking for `activity=1` get the old words from the relay: "waiting for you" becomes "using a tool" and `limited` becomes `stopped`, exactly what they see today.
- **An open question after the turn needs no new field.** The Mac sends the ended line as today. The new page knows that a question is open and no turn is active, and says "waiting for you" itself.

No one-way changes. Nothing is persisted beyond the relay's 15-second snapshot.

## Phased Tasks

### 1. The reader knows when a turn is over

- [x] `app/common/claude_log.gd`: track launched and resumed helpers, hold the turn at `end_turn`, end them from their reports, name the usage limit.
- [x] `app/common/agent_log.gd`: optional reason on `finish`, `blocks` on questions.
- [x] `tests/reader.test.mjs`: hold, two helpers, failure, resume, stop, new prompt, interruption, launch in mid-hold, limit, privacy.

### 2. Desktop and iPhone say it

- [x] `app/common/activity.gd`: "waiting for you", "hit its usage limit".
- [x] `app/common/iphone/project_events.gd`, `app/common/iphone/mac.gd`: pass `blocks` and the reason, also after a reconnect.
- [x] `tests/status_test.gd`: the status line for both agents, and what a phone is sent.

### 3. The web says it, without breaking older ones

- [x] `web/relay/src/schema.mjs`, `worker.mjs`, `http.mjs`: new words, header, old words for older pages. Gates: the GET filter and `stream` in the Worker, and the two socket URLs and cached variants (three from now on) in Node.
- [x] `app/common/sites.gd`: new words only after the header.
- [x] `web/viewer/src/live.js`, `status.js`; rebuild `web/relay/public/plane.html`.
- [x] Web, relay and parity tests.
- [x] `web/relay/build.mjs`: match the schema import by pattern. It matched the exact line, so a new import broke the Sites package. Found by its test.

### 4. Docs

- [x] `docs/guide.md`, `CHANGELOG.md`; `web/README.md` or relay docs if they state the format.

## Verification

Commits `f2b17cc`, `71275d2` and `5ccea8c`. `npm test` 61 passed, 1 skipped (Windows). Viewer 80, relay 8, E2E 4, phone projection passed. The old and new readers over 40 real chats: turns that finished while a helper ran went from 167 to 0, with no doubled ending and no event without a turn.

## Risks

A helper that dies without a report keeps the turn open until 15 quiet minutes pass, and later turns in that chat until a prompt follows such a pause. Not seen in 208 cases. The notification format is undocumented: if it changes, turns would hang the same way, and the reader test documents the format. Early sign: "working with a helper" long after the chat is done.
