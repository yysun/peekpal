# File change counts

[Requirements](../../../../reqs/2026/12/16/req-file-change-counts.md) · [Verification](../../../../tests/test-file-change-counts.md). Base `f636cfc10855b5ce2d9de130267dc09be5490f3b`, clean entry.

Codex Desktop stores FileChange as an item_completed event with a path-keyed changes object. The prior turn had 23 completions and no paired patch events. Extend the current History projection and existing watch formatter. Only aggregate numbers enter the additive files field. Keep paths as in-memory digests for counting. Retain the original operation outcome for duplicate IDs, allow a matching structured success to supply missing details after a paired success. Count an update with a move once by its recorded key. No schema migration, new dependency or one-way change. Reverting restores the old private stream.

## Phased Tasks

### 1. Correct and prove per-turn counters
- [x] Add isolated reader regressions for success, failure, repeated paths, duplicates and mixed encodings, incomplete writes, turn boundaries and private fields. Reproduce the missed event before fixing src/history.js.
- [x] Update src/viewer.js, README and the isolated CLI scenario. Reuse the existing transport for snapshot and update.
- [ ] Run npm test and npm run test:e2e. Verify actual project SSE against independently counted records and replay the previous implementation turn against the committed file set. Stop temporary processes and save no live session capture.
