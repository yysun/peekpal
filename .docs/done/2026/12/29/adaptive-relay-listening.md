# WebSocket relay listening

## Summary

The Mac shares filtered changes without periodic uploads. The browser and iPhone receive activity and voice notices on the same authenticated WebSocket protocol for both relays. Each listener downloads its own missing speech over HTTPS.

## Verification

VR risk: non-low — authenticated sockets, private speech, audio continuity and coordinated deployment
VR review round: 1; reviewer: reused

1. **Publishing complete.** Both sources passed filtered event, tool-counter, no-viewer, unchanged-state, Stop, pairing and access checks.
2. **Quiet listening complete.** Browser and native fixtures verified Waiting without stale headlines, resumption, idle fades, mute, calls, direct Wi-Fi and outage recovery.
3. **Speech complete.** Demand, expiry, cancellation and muted-Mac checks passed. Both servers delivered independent audio cursors and continued serving the phone after the second listener left.
4. **Transport complete.** Authenticated sockets carried notifications without PCM or HTTP fallback. Native TLS delivered consecutive and rolling lines across renewal. The final run recorded 5,634 ms without a GET and 63 listener checks in five seconds.
5. **Rollout complete.** Owner-private Site 30 served the updated viewer and a valid authenticated notice. The signed app replaced the original at 1.0.0 build 1.0.3 with unchanged identity and storage paths. The Mac watcher reloaded matching scripts. Living docs reflect the matched-version requirement.

All plan tasks and CR complete. Final selection passed 126/126 with no skips. Physical listening and battery use remain unmeasured. No hosted Node deployment or public release was requested.

VR passed: all acceptance criteria complete

## Live playback follow-up

**Web viewer confirmed by the owner on 2026-12-29.** The private Site showed headlines with Voice off. With Voice on at 100% and Music and Effects off, the owner confirmed audible speech. Browser diagnostics showed two consecutive speech notices (lines 8 and 9), successful HTTPS audio downloads across a WebSocket renewal and active Web Audio playback.

**iPhone follow-up.** The owner reported hearing one spoken headline on build 1.0.3. Consecutive playback passed automated tests. Continued playback on the physical iPhone and battery savings remain unverified.

## Notes

A silent Mac and a disconnected Mac look alike until a new event arrives. The rolling audio window cannot replay missed lines. The relay still checks storage to refresh voice demand and expire activity. The Site also needs shared state across Worker instances.

Milestones 7580971, a205fba, dc7f55d, a76c87b and 0f8d391. Only the final socket implementation was deployed.

A local Node process running the SQLite relay and two synthetic listening clients used 74.75 ms of CPU over 30.00 seconds after the feed went quiet, about 0.25% of one core. Both sockets stayed open. This single sample includes client overhead and says nothing about hosted D1 charges or phone battery use.

WebSocket notifications replaced the proposed adaptive HTTP polling on both clients. The iPhone checks its socket less often while quiet. The private Site adapts its internal D1 checks to speech activity.
