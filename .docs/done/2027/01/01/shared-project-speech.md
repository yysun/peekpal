# Shared project speech

## Summary

The desktop already read both projects, but it threw away speech from whichever one was outside the window's selection. Agent updates now share the delivery queue and preserve the chat's voice through automatic project changes. The repository lock limits speech and headline requests. Background updates remain local to the desktop and get isolated requests when summaries are enabled.

## Verification

VR risk: non-low — shared speech, concurrent model requests and project privacy
VR review round: 1; reviewer: reused

1. Both readers produced ordered playback in direct and summary modes. Repeated wording, duplicate suppression, pacing and chat voices passed.
2. Fast replies, superseded switches, the deadline backlog, dormant history and replies after switching passed.
3. Lock, mute, withdrawal, account conflict, clone replacement and local-only delivery passed.
4. The loopback model received isolated requests. Lock cancelled pending background work and prevented further submissions.
5. All nine changed scripts matched the live viewer’s staged copies. Its replacement process reported both readers ready, watching and generating a local story.

All AP tasks are complete. The selected suite passed 155 tests and skipped eight Windows-only cases. Installed Qwen reached four headless playback starts. Speaker output was not recorded. The fixture reported an ObjectDB shutdown warning, and cleanup checks found no remaining test processes or homes.

VR passed: all acceptance criteria complete

[Playback and viewer evidence](../../../../tests/test-shared-project-speech.md) covers both log formats, direct and generated speech, and the running development viewer. On macOS, `npm test -- --since 67ccc88` passed 155 tests with eight Windows-only skips.

- AR risk: non-low — private log inventory and playback across scene changes. AR review round: 3; reviewer: reused. AR passed: no blocking architecture flaws. The plan covered in-flight generation and unfinished playback at the deadline.
- SA risk: non-low — overlapping chats and lock boundaries. SA review round: 2; reviewer: reused. SA passed: no blocking scenario gaps. The scenarios include a fast answer while a switch is blocked, followed by a later selected update.
- CR risk: non-low — cross-project privacy, model scheduling and speech continuity. CR review round: 2; reviewer: reused. CR fixed: Preserved the unread prefix, prevented model starvation, interleaved same-scan updates, suppressed muted catch-up and kept the reader and voice across Claude worktree copies; rerun result passed.

## Notes

The existing watcher reloaded the changes. Visual auto-follow remains independent of which chat speaks. No persistent settings changed. The commits are local.
