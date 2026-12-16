# File change counts

[Requirements](../../../../reqs/2026/12/16/req-file-change-counts.md) · [Verification](../../../../tests/test-file-change-counts.md). Base `f636cfc10855b5ce2d9de130267dc09be5490f3b`, clean entry.

Codex Desktop stores FileChange as an item_completed event with a path-keyed changes object. The prior turn had 23 completions and no paired patch events. Extend the current History projection and existing watch formatter. Only aggregate numbers enter the additive files field. Keep paths as in-memory digests for counting. Retain the original operation outcome for duplicate IDs, allow a matching structured success to supply missing details after a paired success. Count an update with a move once by its recorded key. No schema migration, new dependency or one-way change. Reverting restores the old private stream.

## Phased Tasks

### 1. Correct and prove per-turn counters
- [x] Add isolated reader regressions for success, failure, repeated paths, duplicates and mixed encodings, incomplete writes, turn boundaries and private fields. Reproduce the missed event before fixing src/history.js.
- [x] Update src/viewer.js, README and the isolated CLI scenario. Reuse the existing transport for snapshot and update.
- [x] Correct the review finding on exact file-content echoes, including declined and pending edits. Verify privacy and operation counts independently.
- [ ] Run verification alongside the operator's existing server. Support an explicitly selected loopback port in serve and watch, isolate the temporary key by port and test the alternate port without changing the default. Update README.
- [ ] Run npm test and npm run test:e2e. Verify actual project SSE against independently counted records and replay the previous implementation turn against the committed file set. Stop temporary processes and save no live session capture.

## Evidence

- `35b6e29` reader, CLI and regression cases. A replay of the previous turn reproduced 0 edits for 23 completed items before the change. Two new reader cases failed before the fix and passed with the paired patch test after it.
- Verification adjustment before rerun. Port 4321 is occupied by the operator's previous PeekPal process in this checkout. Stopping it would disconnect the user. Retain 4321 and its existing credential lookup by default. Allow `PEEKPAL_PORT` for isolated verification with a separate temporary key. Use the actual server and CLI for both checks.
