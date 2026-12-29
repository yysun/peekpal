# Relay viewer demand

The heartbeat policy is superseded by [WebSocket relay listening](plan-adaptive-relay-listening.md).

Base d978955bcf58c3ce818384f3d8bc364e4fb6b853. Keep the existing valid zeroed offline snapshot for initial negotiation and idle heartbeats. Use a server-only watch expiry in existing transient JSON, stripped from GETs. No migration or irreversible step. Missing capability on legacy servers retains continuous publishing. First viewer may wait one heartbeat plus transport latency.
## Phased Tasks
### 1. Detect viewers
- [x] worker.mjs renews a 12s watch window for viewer reads, preserves it atomically on same-run writes and returns remaining time in a header. http.mjs excludes broadcast reads and counts authenticated open sockets on publisher responses.
### 2. Gate publishing
- [x] sites.gd switches between empty heartbeats and fresh snapshots on demand independently of audio. Preserve grant refresh and clear. Document rollout and latency in both guides.
### 3. Verify
- [x] Add expiry and desktop idle/wake regression coverage. Run npm test -- --since d978955 and exercise the story scenarios.

## Evidence
AR risk: non-low — coordinated desktop and relay protocol changes
AR review round: 1; reviewer: new
AR passed: no blocking architecture flaws

32719f6 implemented both ends and the guides. The changed-file run passed 42 of 44 checks. An older fixture searched the new empty heartbeat for event counters, so its completion check now waits for a ready snapshot. The Godot import for voice also timed out under concurrent load. Rerun both affected files serially with the original assertions and timeouts.

The serial rerun of web/relay/tests/desktop.test.mjs and web/viewer/tests/relay.test.mjs passed 26/26. Combined coverage is 44/44. ET used the executable scenarios in these tests and the passing phone integration from the changed-file run.
