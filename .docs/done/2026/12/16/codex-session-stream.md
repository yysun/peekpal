# Codex session stream

[Requirements](../../../../reqs/2026/12/16/req-codex-session-stream.md) · [Plan and verification](../../../../plans/2026/12/16/plan-codex-session-stream.md) · [Usage](../../../../../README.md#see-your-own-codex-events)

## Summary

Run `serve` from a project root to observe local Codex Desktop activity. Use `watch` for terminal text, `watch --sse` for wire frames or `watch --json` for structured lines. The HTML replay is unchanged.

## Verification

Independent review covered the change from `f2fff35`. The real-session check used the foreground CLI on macOS. No transcript or capture was saved.

AR risk: non-low — Local session privacy, archive identity, and concurrent SSE clients require verification across the reader and CLI.

AR review round: 1; reviewer: new

AR passed: no blocking architecture flaws

CR risk: non-low — Local archive privacy and shared SSE delivery.

CR review round: 1; reviewer: new

CR blocked: invalid histories and private text reached the feed, and corrections and partial writes can misstate current activity.

CR review round: 2; reviewer: reused

CR fixed: all four reported regressions resolved; rerun result passed

### Final verification review

VR risk: non-low — Private archive access, project isolation and shared local streaming.

VR review round: 1; reviewer: reused

1. **Project scope complete.** The Node 22.23.4 probe matched a Desktop thread and its project header. Reader tests covered arrivals, exclusions, membership changes and invalid histories.
2. **Activity evidence complete.** Tests covered turn state, timing, filtered and corrected messages, command and edit results, repeated token totals, interruption and uncertainty. The live session reported zero paired edits despite repository changes. Counts cover recognized archive events only.
3. **Streaming complete.** Integration and CLI checks verified one poller, all three views, matching snapshots, reconnects, corrections, removals and suppression of duplicate and incomplete writes.
4. **Local access complete.** Review and isolated tests verified read-only archive access, owner-only credentials, rejection of unauthorized requests, private-field filtering, shutdown on archive loss and credential cleanup. Assistant prose filtering remains best-effort.
5. **Live demonstration and documentation complete.** The recorded live run showed one active session in snapshot 1 and successful commands increasing from 23 to 24 in update 3. Both processes stopped. README documents usage, limits and recovery. The design diff was empty.

All six plan tasks are complete. CR passed after fixes at `38d28d9`. `npm test` passed 13/13 and the isolated CLI E2E passed 1/1. No implementation changes followed CR.

VR passed: all acceptance criteria complete

## Notes

The archive is local and version-specific. An empty view cannot establish that all work has stopped. Use the original session for authoritative results. A fresh connection gets the current snapshot. No history is replayed.
