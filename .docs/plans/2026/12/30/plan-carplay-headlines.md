# Verify the existing media card

Base `b26630bc84f56b93ca3488475311cbdd2cab0f65`. Existing uncommitted iPhone audio work is input to the trial and stays separate. No migrations or deployment changes.

## Phased Tasks

### 1. Separate publication from rendering

- [x] Check the native publisher in experiments/iphone/listening.h against the prior isolated simulator readback. Verify the two values and playback state.
- [x] Check physical device availability with xcrun devicectl list devices and [Apple’s simulator prerequisites](https://developer.apple.com/documentation/carplay/testing-your-app-in-carplay-simulator). Limit the probe to this session. If unavailable, retain the visual gate and stop before device work.

### 2. Make the device trial repeatable while the phone is away

- [x] Reuse tests/story-home.js and tests/app.js in tests/carplay.mjs. Use disposable session, project, history and settings. A test-only SceneTree observes the normal phone share snapshot. Run interactively with a disposable pairing or rehearse headlessly without pairing. Bound runtime and clean up on errors, cancellation and normal exit.
- [x] Rehearse both distinct updates through the real reader, check early exit and cleanup, and run npm test with tests/carplay.test.mjs. This covers the Mac feed only. The user deferred physical testing until they reconnect.
- [ ] Run .docs/tests/test-carplay-headlines.md with the approved live feed because the existing viewer owns the port. Compare both confirmed artist values in one uninterrupted session. Do not extrapolate from the Lock Screen or a blank simulator surface.

Milestone `a4bcdb3` passed the headless rehearsal, terminal walkthrough and cancellation check. Device observation deferred until the user reconnects.
