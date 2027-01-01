# Worktree reminder at turn end

Repeat notice timing superseded by the [15-minute worktree cooldown](../../../../reqs/2027/01/01/req-worktree-reminder-cooldown.md). Each live completion still gets its own check.

Story base 830fa85723efd4aea8e1f32cb0382e48e3e2932e. Correction starts from 815630d plus prior uncommitted verification records. Supersedes the five-minute plan and its timed acceptance tests. Preserve the earlier Git boundary and voice work. No migration.

## Phased Tasks

### 1. Report one checkout snapshot after each live completion

- [x] Keep one entry per completion, including same-reader batches. Replace pending timers with a completion-only worker check through the shared reader and session. Only the desktop receives counts, with the originating reader for withdrawal handling. Drop queued snapshots from withdrawn chats. Ignore replay history and avoid status calls between turns.
- [x] Remove the automatic balloon and its glow. Preserve the on-demand and commit balloons. Reuse Plane headline drawing with a light umber face. Give chat delivery priority, allow reading time, then restore the prior headline without audio or sharing. Handle queued notices independently and avoid stale restores on new messages or view changes.
- [x] Keep local speech, privacy filtering, mute-at-arrival and delivery checks, including remote audio still in flight. Update docs and installed tests for the changed behavior.
- [x] Run npm test, verify the matching installed viewer scenarios and inspect a sample notice in the rendered scene at 960 × 600.

## Earlier milestones

bc2bc29 and 4758105 established per-worktree counts. 7b1199b and 815630d added local speech without stopping buffered phone audio. Their desktop checks passed after corrections. The timing and automatic balloon behavior are retired by the user's explicit decision.

## Turn-end verification

- f94a689 replaced the timer and automatic balloon with one status check per live completion. The installed scene counted two calls and two local notices for two completions batched from one reader, with no additional status calls during idle scans. Controlled local voice and Relay tests passed.
- de04814 immediately clears incoming and outgoing Git notices on entry to photo mode and handles empty replay. The initial npm test run passed 96 checks and failed the newly added photo assertion (exit 28) against its earlier installed app copy. The updated installed case passed both focused and independent checks. The final npm test selection passed 60/60 with no skips.
- Godot 4.8 on macOS Metal, 960 × 600, showed “3 uncommitted files on main” in light umber and then restored the ordinary headline and topic. The preview used synthetic activity. No physical Windows or phone run.
