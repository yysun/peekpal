# Adaptive Relay listening

HTTPS speech pickup is superseded by binary-relay-voice. The event-only Mac publishing and quiet-state rules still apply.

The owner wants quiet iPhone listening with fewer requests and no periodic Mac heartbeat. They approved sending changes to their private relay with no viewers, keeping all events and showing Waiting for updates when the Mac is silent.

- [x] With updated Mac and relay, publish the initial state and all existing filtered changes, including tool activity, even without viewers. No periodic Mac post when unchanged. Do not identify viewers. Preserve Stop, pairing and access guards.
- [x] After silence show Waiting for updates without stale headlines. An authenticated listener can join or stay connected, keep local music and resume on changes. Preserve Stop, mute, calls, true network outage recovery, direct Wi-Fi and idle fades. A quiet Mac and a disconnected one cannot be distinguished without a new event.
- [x] Keep private speech opt-in and bounded. After silence deliver a fresh eligible headline from its first chunk for either source, even when the Mac speaker is muted. Do not start remote-only synthesis or send audio without current demand. No replay of skipped, canceled or interrupted lines.
- [x] Use authenticated WebSockets for activity and speech notices in the browser and both native modes, with the same protocol on private Sites and Node. No HTTP notification fallback. Download announced speech over HTTPS with independent cursors. Reduce idle wakeups and test rolling lines, mute, reconnection and planned socket renewal.
- [x] Deploy to the existing owner-only Site and install over the original iPhone app with the same identity, settings storage and build. Verify the Mac code and document how it takes effect.

No new voice archive, public push or release. The relay remains a live snapshot. Canceled or replaced lines, missed network windows and iOS termination cannot be recovered. No battery percentage claim. Update README.md, README.zh-CN.md, web/README.md, web/relay/{README,SITES}.md, docs/iphone.md, docs/remote.zh-CN.md, CHANGELOG.md and the docs index. Supersedes only the heartbeat policy of relay-viewer-demand and the earlier heartbeat assumptions in this plan. No open questions.

The current message settings, source selection and privacy filters still decide what may leave the Mac. Removing heartbeats never enables a disabled event.

## Final transport decision

Update the Mac, both clients and the selected relay together. During socket loss, the native app can check access over HTTPS to restore the socket. It must never display updates from that response. The Site checks D1 while a viewer is connected. Node pushes changes on receipt. The owner waived compatibility and extended the socket-only requirement to both servers. The earlier timed HTTP polling plan is superseded. No hosted Node installation was requested.
