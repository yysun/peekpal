# Live activity plan

[Requirements](../../../../reqs/2026/12/23/req-live-activity.md) · [E2E checks](../../../../tests/test-live-activity.md) · Git base `4dffbf4`

## Evidence from real chat files (17 Claude, 12 Codex)

- Claude: a running tool was on disk after 0.2 s. Every row of one reply repeats the same `usage` and `message.id` (1,755 replies, no differences). Replies carry `output_tokens_details.thinking_tokens`, except on CLI 2.1.219. After `end_turn`, 52 turns woke again without a typed prompt, for example on a background task notice.
- Codex: 0 tool-start records in 112 turns. Finished items have unique ids and `started_at_ms`/`completed_at_ms`. `token_count` holds cumulative totals. A changed total always equalled `last_token_usage` (643 of 643); 2 rows repeated a total. `turn_context` names the model and usually follows `task_started`. Largest prompt 379,505 tokens.
- Chat files reach 31 MB, so rereading a file for every change is too slow. The four Git reads take about 15 ms each here.

## Decisions

1. **Same connection, new event types.** `/stories` gains `turn.started`, `tool.started`, `tool.finished`, `model.replied`, `turn.finished` and `git.changed`. Stories keep their shape. `id` now counts all events. The snapshot gains `active` only while a turn is active. No replay.
2. **Separate incremental reader.** `src/activity.js` keeps a byte offset per file and reads complete new lines only. The story reader is untouched because it rereads whole windows by design. First sight of a file reads up to its last 64 MiB in 8 MiB pieces to learn the current turn, twice the largest Claude chat here. If the turn began earlier than that, the rest of it is not reported, so partial totals never look complete. A line over 8 MiB is skipped and reading continues after it. The refusal of mixed Codex accounts is kept.
3. **No old news.** Events are emitted only for rows newer than both the server start and the previous scan less 30 s, on first sight of a file. Files idle for over 10 minutes are not read until they change. An active turn silent for 15 minutes leaves the snapshot. It returns, and still reports its end, when its file changes.
4. **Turn rules.** Claude: a typed prompt starts a turn and any stop reason other than tool use ends it. A reply with a new `message.id` while no turn is open starts another in the same project, which covers wake-ups. A slash command row only sets the project, and the first reply after it starts the turn, because local commands such as `/model` never get a reply. Its elapsed time therefore leaves out the first wait. Later rows of a finished reply never reopen a turn. Codex: task records. A start while another turn is open closes the first as `unknown`. A finished turn closes its running tools.
5. **Cost is computed in code from raw counts** in `src/pricing.js`, dated, with a source link per vendor. Priced per reply because long prompts change the rate. Claude fast mode doubles it and US-only inference adds 10%. Codex does not record fast mode, so standard rates apply. A turn with any unpriced reply has no total.
6. **Git totals, not attribution.** A baseline is taken at startup, then compared after a scan that saw a turn finish, even if another chat is still working. A repository without commits has no baseline until its first report after a commit. Commits come from `rev-list --left-right`, so an amended or switched history reports no commits instead of wrong ones.
7. **Slow viewers.** A burst can exceed Node's 16 KiB write mark in one tick, which today disconnects a healthy viewer. Disconnect at 1 MiB unread instead.

## Event contract

Every activity event has `session`, `turn` (integers made up by this server run), `app` (`claude` or `codex`) and `at`. `tool` counts within a turn. `total` is `{elapsedMs, tools: {finished, failed}, tokens, costUsd}`. `tokens` is `{input, cacheRead, cacheWrite, output, thinking}`, where input excludes both cache counts and output includes thinking. `thinking` is null when the app did not record it.

| Event | Other fields |
|---|---|
| `turn.started` | none |
| `tool.started` | `tool`, `kind` |
| `tool.finished` | `tool`, `kind`, `ok`, `durationMs` or null |
| `model.replied` | `model` or null, `tokens`, `costUsd` or null, `total` |
| `turn.finished` | `outcome` (`completed`, `interrupted`, `stopped`, `unknown`), `total` |
| `git.changed` | only `commits`, `committed` and `uncommitted` (`{files, added, deleted}`), `untracked` or null |

Kinds: `command`, `edit`, `read`, `search`, `web`, `agent`, `tool`. Snapshot `active` entries hold `session`, `turn`, `app`, `startedAt`, `model`, `running` (`tool`, `kind`) and `total`.

The change is additive and nothing is persisted. Field names become a contract once outside viewers use them. Today every viewer is in this repository.

## Risks

- Chat formats are undocumented and can change. Unknown rows are skipped, so the failure is missing activity. Early sign: turns with no tools or tokens.
- Prices go stale. A new model shows no cost until added.
- Cost misses subagents and requests the chat file does not record, so it reads low. Server-side web search fees are not priced; none appeared in 1,757 replies.

## Phased Tasks

### 1. Activity is derived correctly from chat files

- [x] `src/pricing.js` with Claude and OpenAI list prices, and tests against hand-worked costs, including long prompts, cache writes, fast mode and unknown models.
- [x] `src/activity.js` for both apps, reusing the Codex ownership check in `src/read-story-chats.js`. Tests for kinds, duplicate rows, split lines, slash commands, wake-ups, interruptions, other projects, subagents, mixed accounts, oversized lines, old history, replaced files and privacy.
- [x] `src/git-totals.js` using the existing Git helper, with tests for commits, uncommitted and untracked files, amended history, two turns ending together, a repository without commits, and non-repositories.

### 2. The stream carries it

- [x] `src/stream.js`: activity frames, active turns in the snapshot, the unread limit and a burst test.
- [x] `bin/peekpal.js`: feed each scan to the reader. An activity failure is reported once and never stops stories.
- [x] `src/viewer.js`: story-only output for the default and `--stories`, including no `active` in the snapshot.

### 3. It is proven and documented

- [x] Terminal E2E for [the checks](../../../../tests/test-live-activity.md), then the real server on real chats, comparing token totals with an independent count.
- [x] README: event reference, cost meaning and limits.

## Evidence

- `d743e92` reader, prices and Git totals. `7a65048` stream, viewer output and README. `0de00ed` review fixes.
- 43 of 43 unit tests, 4 of 4 terminal E2E cases and the Living Type check passed on Node 22 and Godot 4.8. The first-read window is 64 MiB instead of the planned 8 MiB, changed in plan review.
