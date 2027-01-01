# Shared project speech

With two agents working in different folders, a listener loses updates from whichever project the window left. A long queue can also be cut off by the switch deadline. One unlocked desktop window should let the listener follow both.

- [x] With local voice on, fresh eligible agent updates (including questions and final replies) from Codex Desktop and Claude Code play once in one ordered queue. Preserve distinct repeated wording, playback pacing and chat voices across project changes.
- [x] Auto-follow still selects the latest turn. A fast answer, a superseded target, a reply after leaving or a backlog at the switch deadline must not disappear or play twice. Old snapshots and restored stories stay silent on handoff.
- [x] Keep other projects' speech local and filtered. Keep user readbacks, saved stories, screen headlines, replay, phone and Relay scoped to the selected project. Respect account, workspace, lock, mute and withdrawal. A clone replacing the opening linked worktree is outside the locked repository. No catch-up of hidden history.
- [x] With a model, each fresh eligible background update gets its own isolated summary request, with no cross-project context. Lock cancels outstanding background work and prevents new requests.
- [x] Exercise both log formats together through desktop playback, direct and with summaries for both projects. Verify the running development viewer loads the change.

Scope is live desktop agent speech in one window. Use the configured source across all eligible projects when unlocked. With a model, send each project's updates separately for short headlines, including background updates. Lock limits requests to the current project. No persistence, cross-window coordination, remote feed expansion or retry of failed synthesis. Explicit interruptions (replay, settings changes, manual navigation) retain their controls.

Changes the follow and voice rules in docs/guide.md and both READMEs. Earlier cross-project flights and headline parity records remain history. No whole document superseded. No blocking questions.
