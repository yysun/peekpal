# Watch one Codex workspace on an iPhone
The phone currently repeats a staged flight. A developer wants to glance at real work away from the Mac screen. Test whether a live Plane view stays responsive without exposing chat content.

- [x] A standalone opt-in Godot trial on one Mac sends current Codex activity and project Git counts to one paired native iPhone on Wi-Fi. No Node runtime, cloud or extra model calls. Leave shipped desktop use unchanged.
- [x] Show connection state and request iOS local network access. Reject invalid credentials, keep unauthenticated peers from receiving events and show disconnection instead of stale live activity. Send only anonymous event types, categories, counts, timings and outcomes. Exclude conversation, tool strings, paths, IDs and other agents.
- [x] Real Codex activity reaches Plane within one second of desktop receipt. Exercise turn, model, tool success/failure and completion, plus a visible commit celebration. Sustain the 30 FPS target (at least 29.4 average over 60 seconds, as in the tested demo) at terrain 82.

This is a reversible development experiment. Exclude discovery, background operation, automatic reconnect, replay, history, live prose, additional views and public distribution. No existing requirements, plans or living rules superseded. Add a trial guide to the docs index. No open product questions.

Pairing and disconnect behavior superseded by [iPhone discovery](../../../../reqs/2026/12/25/req-iphone-discovery.md).
