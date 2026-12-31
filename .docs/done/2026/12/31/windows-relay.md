# Windows Relay

## Summary

Windows can publish to Node or a private Site. The owner’s Site accepts separate Windows and Mac keys for one active feed. Windows buffers Qwen speech before sending it. A shared Site can switch publishers, so its phone status identifies the Site.

## Verification

AR risk: non-low — speech pacing and listener access.
AR review round: 6; reviewer: reused.
AR passed: no blocking architecture flaws.

Round 2 switched to the built-in Windows helper when Windows refused the modified inventory executable. Round 3 identified the risk of a second writer copying a published run ID. Round 4 bound run IDs to authenticated slots. Round 5 covered bursts.

CR risk: non-low — protected credentials, shared publishing and speech.
CR review round: 2; reviewer: reused.
CR fixed: shared Site labels, Windows setup and voice guidance corrected; rerun result passed.

VR risk: non-low — Windows credential protection, shared publishing rights and speech delivery.
VR review round: 1; reviewer: reused.
VR passed: all acceptance criteria complete.

1. Eligible Windows viewers passed Node approval, browser pairing, automatic Sites setup and timed Settings handoff.
2. Real DPAPI tests covered wrong scope, damaged credentials and missing writer. Restore, Stop, refresh, Start, Forget and failed approvals passed.
3. Mixed Codex and Claude fixtures verified distinct planes, speaker selection, phone read access, direct recovery and foreground and locked speech. Shared Sites use a neutral label.
4. Both READMEs, guides, setup instructions, index and changelog cover Windows and shared-feed limits.
5. Controlled Qwen bursts verified buffered startup, listener renewal, ordered overlap, short lines and cancellation.
6. A 50-event burst retained the newest headline and 32 ordered cues. Stale writes and handoff replay were rejected.
7. Local Worker tests confirmed both keys and lease ownership. Reported private deployment v40 preserved Mac and service access. Windows restored saved access and advanced the live sequence from 10 to 27 to 28.

All plan tasks are checked. The final Windows run passed 128 tests with eight skips. The user confirmed phone speech and messages before the pacing adjustment. Post-change physical playback and a real Mac remain unverified.

## Notes

The earlier `npm test -- --since f0c3ce5` run had 135 passes, 29 skips and two Windows teardown errors on the same nested worktree fixture. After closing its remaining reader, the isolated nested worktree test and teardown passed. The final `npm test` covered 25 files. The Windows integration used a headless phone and synthetic PCM. No test processes or temporary Site checkout remain.

Each window follows one project including linked worktrees. Two simultaneous chats in separate repositories stay separate. No reader or project boundary changed.
