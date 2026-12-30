# Turn-end worktree reminder

## Summary

Each successful live turn gets one Git status check in its checkout. A dirty result appears as a deeper umber headline with one sweep of light and an optional local voice line. The previous chat update returns silently unless another message replaces it. The automatic balloon, five-minute delay and periodic status rechecks are gone. Manual and commit balloons remain.

## Verification

AR passed: no blocking architecture flaws
SA passed: no blocking scenario gaps
CR fixed: photo and replay clear active notices and reminder speech while preserving unrelated chat speech; rerun result passed

VR risk: non-low — checkout boundaries, local display and shared speech
VR review round: 3; reviewer: reused

All three revised criteria and all plan tasks are complete. Installed tests verified one Git status check per completion, zero idle checks, headline restoration, question priority, and local-only speech. The 960 × 600 captures show the umber notice and restored headline with its topic.

The photo-mode regression passed independent retesting. The final selection passed 60/60 with no skips. Windows and physical phones were not tested.

VR passed: all acceptance criteria complete

### Visual follow-up

After the turn-end review, the user requested a darker headline and a sweep. The reminder now uses the existing Plane highlight. A Godot 4.8 capture on macOS with sample activity showed the highlight crossing the text once and the darker color remaining afterward. The regression test checks that the sweep starts and advances. All 60 selected tests passed with no skips. This styling change was verified directly.

## Notes

The count includes other edits already in the same worktree. It describes the checkout at completion and can change before playback. The [plan](../../../../plans/2026/12/30/plan-worktree-reminder.md) records the initial photo test failure and reruns.
