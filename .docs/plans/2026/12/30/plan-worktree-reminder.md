# Worktree reminder at turn end

Story base 830fa85723efd4aea8e1f32cb0382e48e3e2932e. Correction starts from 815630d plus prior uncommitted verification records. Supersedes the five-minute plan and its timed acceptance tests. Preserve the earlier Git boundary and voice work. No migration.

## Phased Tasks

### 1. Report one checkout snapshot after each live completion

- [ ] Keep one entry per completion, including same-reader batches. Replace pending timers with a completion-only worker check through the shared reader and session. Only the desktop receives counts, with the originating reader for withdrawal handling. Drop queued snapshots from withdrawn chats. Ignore replay history and avoid status calls between turns.
- [ ] Remove the automatic balloon and its glow. Preserve the on-demand and commit balloons. Reuse Plane headline drawing with a light umber face. Give chat delivery priority, allow reading time, then restore the prior headline without audio or sharing. Handle queued notices independently and avoid stale restores on new messages or view changes.
- [ ] Keep local speech, privacy filtering, mute-at-arrival and delivery checks, including remote audio still in flight. Update docs and installed tests for the changed behavior.
- [ ] Run npm test, verify the matching installed viewer scenarios and inspect a sample notice in the rendered scene at 960 × 600.

## Earlier milestones

bc2bc29 and 4758105 established per-worktree counts. 7b1199b and 815630d added local speech without stopping buffered phone audio. Their desktop checks passed after corrections. The timing and automatic balloon behavior are retired by the user's explicit decision.
