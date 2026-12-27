# Private Plane relay and public demo

> The initial deployment state and viewer paths were superseded by [the current relay and HTML viewer](relay-and-html-viewer.md).

## Summary

The public Plane page runs on sample activity and opens the private host selected by the visitor. A self-hosted Node relay pairs browsers and publishes the current Mac feed over WebSockets. The separate owner-private Site uses ChatGPT sign-in. The maintained sources and guides are in [web](../../../../../web/README.md).

## Verification

VR risk: non-low — public navigation, persistent browser authentication and private activity delivery.
VR review round: 1; reviewer: reused.

1. **Complete.** Formal viewer and relay live under `web/`. Pages artifact checks and the phone-width browser exercise confirmed the sample flight, secure origin validation, cancellation and private navigation.
2. **Complete.** Packaged Node integration verified SQLite recovery, concurrent viewers, initial snapshots, exclusive publishing, stop and offline expiry. The ordering regression test and independent 11-transition check passed after `94d21f4`.
3. **Complete.** Separate publisher credentials and five-minute single-use pairing codes protect access. Tests verified session expiry, restart, revocation, role separation and cross-origin socket rejection. The private pairing flow worked in-browser.
4. **Complete.** Both agent fixtures reached a paired browser through Godot without polling. Desktop tests covered existing activity and switching behavior. Committed guides explain visible text and privacy boundaries.
5. **Complete.** The new owner-private Site required sign-in. The recorded post-deployment exercise confirmed both agents, WebSocket stop and an empty follow-up read. The original destination remained unchanged.

All AP tasks are complete. AR passed and CR findings were resolved. Receipts confirm 55 repository tests passed with one Windows skip, 34 web tests, two relay integrations and four desktop E2E tests passed. GitHub publication, physical iPhone and Windows checks remain outside this delivery. Docker was unavailable, and the packaged Node server was tested directly.

VR passed: all acceptance criteria complete

## Notes

Implementation commits were `873393e` and `94d21f4`. The [new private Site](https://peekpal-relay.eric-sun739956.chatgpt.site) is idle after the fixture test. Connecting a real workspace requires authorizing that destination. The manual Pages workflow has not been run.
