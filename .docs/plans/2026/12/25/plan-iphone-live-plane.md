# iPhone live Plane
Base 75b2094e948b32122c8289479eef572022b71dd7. Keep the main working copy and npm package untouched. Use a staged copy of the committed skill with two small entry points in experiments/iphone. The existing signed demo proves native rendering. The main unknown is delivery on the actual LAN.
## Phased Tasks
### 1. Private connection
- [ ] Probe Godot secure WebSocket on loopback with a temporary self-signed certificate pinned by the client, then verify a phone handshake on Wi-Fi. Stop dependent work if unsupported. Limit probe to two build attempts before revisiting architecture.
- [ ] Build a Mac listener on the specified private interface and a landscape phone client. Transfer IP, certificate and random temporary token via paired Xcode device copy for this experiment. Keep private key only in Mac memory. Bound handshake time, clients, payloads and trial lifetime. Pair on first use, display status and stop sharing on expiry/exit. Add iOS privacy reason. Use the existing demo app ID with a local backup for rollback.
### 2. Live activity
- [ ] Subscribe to session.gd activity in one project. Explicitly project allowlisted typed fields and replace identifiers with connection-local handles. Drive the existing Plane activity input, time receipt to acknowledgement after drawing, and sample frame intervals. Ignore history and other agents. Check stale connections.
- [ ] Add projection and connection checks, run npm test and npm run test:e2e on isolated fixtures, execute the device spec, document use, limits and rollback in .docs/iphone-live-plane.md and index it.
No migration, durable event store, public contract or new service. Budget one development trial of up to 30 minutes per launch. Keep only on the development branch pending a decision. Fallback is reinstalling the offline demo and closing the listener.
