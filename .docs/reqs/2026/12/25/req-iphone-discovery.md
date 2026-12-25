Superseded by [iPhone sharing](req-iphone-sharing.md) for pairing, temporary trust, disconnect and relaunch.

# Resume a live flight
The developer currently copies a ticket through Xcode and loses the feed on lock. On one trusted Wi-Fi with one Mac, open the installed native Plane app and get back to the current workspace after unlocking.

- [x] Discover the running Mac automatically without IP entry, cable, device tooling or cloud for discovery and pairing. Show searching when absent and recover if started later.
- [x] Approve the phone on the Mac with a matching phone code and confirm the Mac on the phone. Reject wrong approval, wrong server and unpaired viewers without revealing activity. Preserve encrypted metadata-only streaming and the desktop package.
- [x] After a real iPhone lock longer than the old timeout, unlock and foreground the same app. Automatically reconnect to the same running host without another code, clear stale state, resume fresh activity and show disconnection on loss.
- [x] Exercise failure, success, completion and commit with isolated data. Verify real events within one second from Mac receipt through draw acknowledgement and at least 29.4 average FPS over 60 foreground seconds on iPhone at N=82.

Retain the 30-minute development session. Exclude trust across Mac host restarts, background monitoring, replay, multiple Macs, changing networks, live prose or public release. No blocking questions. Update .docs/iphone-live-plane.md. Supersede Phase 1 pairing and disconnect rules only in the prior REQ and plan.
