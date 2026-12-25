# Discover and resume Plane
Base e9592e8213654bd5c82cf6310026e8a0768a890d. Keep changes in experiments/iphone. No public contract, data migration or new service. Replace the trial ticket and require matching builds. Roll back to the Phase 1 branch point for both endpoints.
## Phased Tasks
### 1. Find one Mac
- [ ] Bounded probe of macOS dns-sd proxy registration and Godot resolution of a single .local name, then on device within two builds. Revisit if unavailable. Raw iOS broadcasts would require special entitlement. Advertise no credentials. Stop advertisement with host. Limit listener to the selected private IPv4 interface.
### 2. Approve a connection
- [ ] Update mac.gd, phone.gd and shell helpers. Retrieve only a public ephemeral certificate by local unicast, then use certificate-validated WSS. Bind a fresh comparison code to that certificate and the specific pending connection. The operator enters the displayed code locally on Mac. Use a private run directory, expire approvals, reject stale/wrong codes, and issue a random memory-only resume credential only after approval. No data before authentication. Refuse takeover during the host lifetime.
### 3. Resume and verify
- [ ] Clear transient activity on loss, retry with bounded timeouts, retain the pinned endpoint on pause and resume without reapproval. Measure uninterrupted foreground frames. Exercise rejection, disconnect, retry, paired exclusion, Mac absence and actual phone lock. Run projection and trial checks, npm test and npm run test:e2e. Update the living guide and record evidence.
