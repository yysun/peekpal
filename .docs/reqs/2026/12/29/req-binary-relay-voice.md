# Binary relay voice

A phone and browser listening to one Mac currently make an HTTPS request for each speech update. Deliver spoken headlines directly on each authenticated live WebSocket.

- [x] Both private Sites and self-hosted Node stream binary PCM for listeners with Voice on. Muted viewers continue receiving activity without audio. No HTTP voice or notification requests from updated clients. Keep existing origin, pairing, revocation and publisher checks.
- [x] Play fresh lines in the live web viewer and iPhone foreground and background. Preserve independent simultaneous listeners, in-order overlap handling, planned renewals, fresh starts after gaps or mute, Stop, calls and direct Wi-Fi. Keep memory bounded and reject malformed speech.
- [x] Deploy to the same owner-private Site and update the original iPhone in place, retaining app identity, build 1.0.3 and settings paths. Verify deployed assets, live connection and installed identity.

Keep the current filtered Mac publisher, SQLite/D1 snapshot, short rolling window, voice demand, local music, web volume behavior and direct Wi-Fi unchanged. No voice archive, public push, version tag or hosted Node deployment. No measured battery or latency claim. Supersedes the HTTPS speech pickup part of adaptive-relay-listening. Update both READMEs, both remote guides, web/README.md, web/relay/{README,SITES}.md, docs index and changelog. No open questions.
