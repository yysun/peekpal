# Install Plane on desktop and phone

## Summary
PeekPal Demo updates from the public Pages project. PeekPal Live opens the authenticated relay and gets the version deployed there. An open flight stays in progress.

## Verification
VR risk: non-low — release automation, persistent browser storage and authenticated viewer access.
VR review round: 1; reviewer: reused

1. **Complete.** Desktop and emulated mobile Chrome recognized both standalone apps, correct launch URLs and icons with zero installability errors. Offline HTML opened independently.
2. **Complete.** Local workflow checks confirmed stable release and manual triggers, event SHA checkout, artifact tests before upload and exclusion of pushes and prereleases.
3. **Complete.** A simulated foreground event cached B without interrupting A. Relaunch loaded B, HTTP 503 and offline retained B, and reconnection loaded C.
4. **Complete.** Watch live required explicit navigation. Only the sample was cached. The packaged relay loaded its own replacement HTML, had no private worker or cache and returned to pairing after revocation. Worker packaging passed.
5. **Complete.** Both READMEs and web guides cover installation, separate update sources, relaunch and recovery.

All plan tasks complete. TT passed 66 web and 55 root tests. One native Windows test skipped. GitHub execution, private gateway behavior, OS installation and physical device trials remain rollout checks.

VR passed: all acceptance criteria complete

## Notes
No push, tag or deployment. See the [installation guide](../../../../../web/README.md#install-plane) and [verification evidence](../../../../plans/2026/12/27/plan-viewer-pwa.md).
