Superseded by [iPhone sharing](plan-iphone-sharing.md) for pairing, temporary trust, disconnect and relaunch.

# Discover and resume Plane
Base e9592e8213654bd5c82cf6310026e8a0768a890d. Keep changes in experiments/iphone. No public contract, data migration or new service. Replace the trial ticket and require matching builds. Roll back to the Phase 1 branch point for both endpoints.
## Phased Tasks
### 1. Find one Mac
- [x] Bounded probe of macOS dns-sd proxy registration and Godot resolution of a single .local name, then on device within two builds. Revisit if unavailable. Raw iOS broadcasts would require special entitlement. Advertise no credentials. Stop advertisement with host. Limit listener to the selected private IPv4 interface.
### 2. Approve a connection
- [x] Update mac.gd, phone.gd and shell helpers. Retrieve only a public ephemeral certificate by local unicast, then use certificate-validated WSS. Bind a fresh comparison code to that certificate and the specific pending connection. The operator enters the displayed code locally on Mac. Use a private run directory, expire approvals, reject stale/wrong codes, and issue a random short-lived resume credential only after approval. No data before authentication. Refuse takeover during the host lifetime.
### 3. Resume and verify
- [x] Clear transient activity on loss, retry with bounded timeouts, retain the pinned endpoint on pause and resume without reapproval. Measure uninterrupted foreground frames. Exercise rejection, disconnect, retry, paired exclusion, Mac absence and actual phone lock. Run projection and trial checks, npm test and npm run test:e2e. Update the living guide and record evidence.

## Probe and revision
3ac7710 found the Mac and rejected an incorrect code. Initial Wi-Fi FPS 29.54. A 13s pause recovered, but a confirmed lock and unlock returned to discovery with no resume on the still-running host. A memory-only client credential cannot cover a fresh viewer after suspension. Keep only the current short-lived flight token, address and pinned certificate in the iOS app's private temporary folder. Clear expired or explicitly forgotten entries. This is disposable cache, no durable identity and no host restart trust. Keep the same 30-minute server limit. CR also found that an impostor could falsely display live status by sending a key without local approval.
- [x] Before accepting activity or caching trust, require the user to confirm a second matching value on the phone after Mac approval. Bind it to the pending certificate and token. Test forged initial status and wrong-server resume. Retest the actual iPhone after lock.

## Verification
9b61ee5 added two-sided confirmation, the short-lived sandbox cache, recovery/forget and isolated tests. Host key mismatch, unconfirmed status, stale credential cleanup, competing viewer, heartbeat expiry, recovery and drawn event checks passed. Test-only Godot runs still warn of 18 ObjectDB instances at exit, also observed in the offline demo. Desktop suite 36 passed, 1 Windows-only skip. Four desktop E2E views passed. The physical iPhone recovered after both process restart and verified lock. The final host was stopped and the phone showed Disconnected and Forget Mac.
