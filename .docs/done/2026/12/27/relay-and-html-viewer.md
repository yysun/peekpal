# Private relay and HTML viewer

## Summary

Watch a Mac workspace in a browser or on a paired iPhone while away from Wi-Fi. The running Godot viewer publishes filtered activity from its existing Codex and Claude Code reader. The Mac remembers the destination for that workspace and restores access from Keychain on launch.

- The [Three.js viewer](../../../../../web/README.md) builds a standalone offline flight, a static Pages demo and a private live viewer. **Watch live** opens the visitor’s own relay. The public page remembers the HTTPS address and never requests activity.
- The [Node.js relay](../../../../../web/relay/README.md) uses SQLite, browser pairing codes and separate phone grants. The [private Sites deployment](../../../../../web/README.md#private-sites-deployment) uses D1 and ChatGPT browser sign-in. Both push live snapshots over WebSocket and support HTTPS reads.
- The [iPhone app](../../../../../docs/iphone.md#watch-away-from-wi-fi) prefers direct Wi-Fi, reads the relay in the foreground when direct access fails and returns automatically. **Wi-Fi** or **Relay** appears beside **LIVE**. Tap the sky to show the gear for five seconds.

## Verification

The original reviews remain in [relay and public Pages](relay-server-and-public-pages.md#verification) and [remembered connections](remember-relay.md#verification). The subsequent native Sites and connection label changes received the following checks.

- The private Site rejected a viewer-only POST with HTTP 403. A fresh WebSocket showed both readers, an advancing heartbeat and matching HTTP state. The 24 focused phone, relay and viewer tests passed.
- On an iPhone 13 Pro Max, a diagnostic build delayed local discovery. The phone restored its Keychain credential and read two HTTP 200 snapshots from Sites before direct Wi-Fi resumed. The owner also reported receiving messages with Wi-Fi off. Worker logs did not independently identify that cellular session.
- All four phone checks passed after correcting a test call. The signed build with the connection label installed and launched with the existing pairing. The on-device appearance of the label was not independently inspected.
- Only the private HTML build contained the flight and stream endpoints. Only the Pages build included **Watch live**.

## Notes

[PeekPal Relay](https://peekpal-relay.eric-sun739956.chatgpt.site) remained owner-only. The experimental PeekPal Plane Site was deleted. GitHub Pages publication remains pending.

The paired iPhone receives the Site service token over the encrypted connection only after the Worker confirms a separate publishing key. That key stays on the Mac. The token can read the entire Site. Rotate it if the phone is lost. Reconnect trusted phones over Wi-Fi after replacing it.
