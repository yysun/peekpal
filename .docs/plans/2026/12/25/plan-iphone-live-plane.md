# iPhone live Plane
Base 75b2094e948b32122c8289479eef572022b71dd7. Keep the main working copy and npm package untouched. Use a staged copy of the committed skill with two small entry points in experiments/iphone. The existing signed demo proves native rendering. The main unknown is delivery on the actual LAN.
## Phased Tasks
### 1. Private connection
- [x] Probe Godot secure WebSocket on loopback with a temporary self-signed certificate pinned by the client, then verify a phone handshake on Wi-Fi. Stop dependent work if unsupported. Limit probe to two build attempts before revisiting architecture.
- [x] Build a Mac listener on the specified private interface and a landscape phone client. Transfer IP, certificate and random temporary token via paired Xcode device copy for this experiment. Keep private key only in Mac memory. Bound handshake time, clients, payloads and trial lifetime. Pair on first use, display status and stop sharing on expiry/exit. Add iOS privacy reason. Use the existing demo app ID with a local backup for rollback.
### 2. Live activity
- [x] Subscribe to session.gd activity in one project. Explicitly project allowlisted typed fields and replace identifiers with connection-local handles. Drive the existing Plane activity input, time receipt to acknowledgement after drawing, and sample frame intervals. Ignore history and other agents. Check stale connections.
- [x] Add projection and connection checks, run npm test and npm run test:e2e on isolated fixtures, execute the device spec, document use, limits and rollback in .docs/iphone-live-plane.md and index it.
No migration, durable event store, public contract or new service. Budget one development trial of up to 30 minutes per launch. Keep only on the development branch pending a decision. Fallback is reinstalling the offline demo and closing the listener.

## Trial record
- 10f885b implemented the isolated endpoints, phone build and checks. Godot 4.8 on macOS completed encrypted loopback and refused both wrong credentials. The first device launch was blocked by the lock screen. The second build paired on Wi-Fi after unlock. Starting the handshake after the first frame avoided a startup timeout.
- Session activity uses the existing reader directly in a headless host, so this trial needs no separate desktop viewer running. Timing uses the Mac clock from activity dispatch to the acknowledgement following frame_post_draw. The phone measures rendered frames over elapsed wall time for one minute. This excludes file polling and does not measure physical panel presentation.
- Local checks passed with the projection test and the scripted loopback trial. Controlled Wi-Fi fixture completed with 70–133 ms acknowledgements and 1,799 frames in 60.003 s. The real workspace produced 1,798 frames in 60.030 s. Desktop tests passed 36 with one Windows-only skip. Four end-to-end views passed.

Pairing and disconnect behavior superseded by [iPhone discovery](../../../../reqs/2026/12/25/req-iphone-discovery.md).
