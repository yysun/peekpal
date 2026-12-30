# Worktree reminder

Superseded by the turn-end headline revision in this story. Previous verification covers the earlier balloon only.

## Summary

Desktop Plane now keeps a glowing changes balloon within reach after five minutes of pending work. The timer follows the checkout and survives unrelated commits. With desktop Voice on, each dirty worktree gets one spoken reminder after queued headlines finish. Muted arrivals stay silent. The reminder stays local. Sending a message back to a chat remains a separate experiment.

## Balloon verification

AR passed: no blocking architecture flaws
SA passed: no blocking scenario gaps
CR fixed: staged gitlinks count and colliding shortened labels have stable IDs; rerun result passed

VR risk: non-low — checkout, account and desktop display boundaries
VR review round: 1; reviewer: reused

All three criteria are complete. The packaged viewer verified both sources, timing, checkout isolation, cleanup, account withdrawal, manual priority and replay/photo behavior. The captures show a visible gold halo at both zoom levels and readable counts. The final selection passed 40/40, with no skips. The earlier fixture failure passed on independent retest. All plan tasks are complete.

VR passed: all acceptance criteria complete

## Voice verification

AR passed: no blocking architecture flaws
SA passed: no blocking scenario gaps
CR fixed: reminders wait for Relay audio and preserve the paired phone’s pending audio without sending a stop signal; rerun result passed

VR risk: non-low — local speech and shared headline playback
VR review round: 2; reviewer: reused

All three reopened criteria and all plan tasks are complete. Installed tests covered one local announcement per dirty worktree, rearming after cleanup, mute and priority handling, privacy filtering, and uninterrupted shared playback. The earlier visual evidence remains valid.

The two selections passed 100 and 69 checks respectively, with no failures. Both skipped Windows Qwen playback. Remote audio queues were simulated.

VR passed: all acceptance criteria complete

## Notes

See the [plan and test results](../../../../plans/2026/12/30/plan-worktree-reminder.md) for the overlapping fixture revision and rerun. Tested on macOS using simulated elapsed time and disposable Git worktrees. No Windows device run. Switching projects or closing the window discards the timers.
