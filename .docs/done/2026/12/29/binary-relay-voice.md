# Binary relay voice

## Summary

The private Site and Node relay now deliver speech on the activity WebSocket to each listener with Voice enabled. The iPhone and live viewer play the incoming PCM directly. The Mac publisher and short relay window are unchanged.

## iPhone listening check after installation

The owner confirmed hearing speech on the updated iPhone running build 1.0.3. They did not specify whether the phone used Relay or direct Wi-Fi, or whether the screen was locked. Recovery after a real call remains unverified on this build.

## Verification at rollout

VR risk: non-low — binary framing, private speech authorization, playback limits and coordinated rollout
VR review round: 1; reviewer: reused

1. **Transport complete.** Both servers delivered binary PCM independently to two listeners while muted viewers received activity only. Authorization, revocation and expiry checks passed. Updated clients made no HTTP speech or notification requests.
2. **Playback complete.** Browser and native TLS checks covered both sources, foreground and background playback, overlap, renewal, gaps, mute, Stop, calls and direct Wi-Fi. Nine full chunks arrived in order across renewal. Both players enforce completion and the 8 MiB limit.
3. **Delivery complete.** Owner-private Site 33 served the matching viewer, manifest and icons. Its authenticated socket delivered a valid header and 24,000 PCM bytes. The signed app replaced the original with unchanged identity, build 1.0.3 and settings paths.

All plan tasks and CR complete. Final selection passed 128/128 with no skips. Physical listening, settings inspection and a live call after installation remain unverified.

VR passed: all acceptance criteria complete

## Notes

- a36418f delivered both relay implementations. d6d08a5 updated the listeners and guides. ae209a0 fixed browser completion and playback limits after review.
- Updated the existing private Site before installing on the phone. Older viewers can still use the previous pickup route. Update self-hosted Node before connecting the new clients.
- Browser audio verification used silent samples and Web Audio diagnostics. The live relay check examined framing without playing or saving speech. No battery or latency measurements.
