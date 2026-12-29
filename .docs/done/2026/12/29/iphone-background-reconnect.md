# Keep the soundtrack playing while voice reconnects

## Summary

A background session retains the local music player through short outages, reconnects the paired Mac or an authorized Relay, then resumes new speech. Recovery expires after five minutes. The same build handles idle Relay publishers.

## Verification

VR risk: non-low — locked playback crosses authenticated routes and handles private speech.
VR review round: 1; reviewer: reused
VR passed: all acceptance criteria complete

1. The owner confirmed continuous music and fresh speech after disabling Wi-Fi while locked. Automated checks verified one player, reconnect metadata and the five-minute cutoff using controlled time.
2. Direct and HTTPS Relay fixtures verified paired recovery, idle wake-up, route retention, muted playback, stale speech suppression and both agent sources. The guides accurately describe Relay demand and rollout.
3. Simulator checks verified Stop, interruption and headphone removal during recovery. These were not separately observed on the physical phone. Tests covered access refusal, foreground return and saved preferences.
4. The signed in-place update retained `com.yysun.peekpal.demo`, version `1.0.0`, build `1.0.3`. The unpublished 5.3.0 candidate includes both changes. All 45 selected, 90 app, 4 E2E, 90 viewer and 8 Relay tests passed. One Windows-only test was skipped on macOS.

All plan tasks are complete. Publication remains subject to separate approval.

## Notes

The phone changes are in c5dd497 and 7378cb4. The Relay demand behavior requires the updated Mac and relay. The installation did not deploy a server. After a successful handoff, reopen PeekPal to resume Wi-Fi discovery.
