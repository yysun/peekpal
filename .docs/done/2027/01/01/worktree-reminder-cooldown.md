# Worktree reminder cooldown

## Summary

6b00727 keeps the first uncommitted file reminder and gives that worktree 15 minutes of quiet from presentation. A fresh completion updates a waiting notice instead of adding a duplicate. A clean result cancels it. The same status call detects a changed commit.

## Verification

On macOS with Godot 4.8, `npm test -- --since 394e46c` selected 28 files. 116 tests passed, 7 Windows checks skipped, 0 failed. This included all four desktop views, project switching, speech and Git effects. No physical Windows or iPhone run.

The [installed viewer scenarios](../../../../tests/test-worktree-reminder-cooldown.md) passed with temporary Git worktrees and a controlled clock. After 30 seconds behind speech, the first reminders played independently. A second agent stayed quiet at 14:59.999. Two completions at 15:00 made two checks and queued one notice. The latest count played once. Partial commit, failed check, photo-mode clean reset, stale queue cancellation, reader withdrawal and return to the project passed. The viewer exited and temporary fixtures were removed.

- AR risk: low — local, reversible queue policy using existing Git and display paths.
- AR review round: 2; reviewer: not applicable
- AR passed: no blocking architecture flaws
- SA risk: low — timing and visibility interactions are reproducible in the existing fixture.
- SA review round: 2; reviewer: reused
- SA passed: no blocking scenario gaps
- CR risk: low — reviewed the diff from 394e46c, including worktree identity, Git headers, muted speech, visibility, privacy and handoff. No new storage, settings, polling or protocol changes.
- CR review round: 1; reviewer: not applicable
- CR passed: no major findings
- VR risk: low — the installed cases and selected checks cover the agreed behavior.
- VR review round: 1; reviewer: not applicable
- VR passed: all acceptance criteria complete

## Notes

The independent review added delayed presentation and a clean check while hidden to the [plan](../../../../plans/2027/01/01/plan-worktree-reminder-cooldown.md). A clean interval between checks cannot be observed if the checked-out commit stays the same. Cooldowns last only for that window.
