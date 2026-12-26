# Phone flight
Base 07a4344120ce44b1368be9bf4f0adc864b482810

Use the phone viewer and Plane's existing speed target. Keep a disposable validated sibling cache tied to the confirmed pairing for city and local mix only. No change to credentials or wire format, no one-way changes. Ignore stale or malformed cache. Avoid resetting stunts during discovery. Main risks are unwanted sound after mute and stale city after forgetting.

## Phased Tasks
### 1. Offline and live flight
- [x] Update experiments/iphone/phone.gd for offline sound, home, retry, forget and cache lifecycle.
- [x] Add touch speed steps 0.5×, 1×, 2× in the existing tap overlay and scale cruise speed in Plane. Reset on launch.
- [x] Update docs/iphone.md and add isolated headless coverage using the phone viewer.
- [x] Run npm test and the phone flight scenarios in .docs/tests/test-phone-flight.md. Real iPhone deferred.

Milestone 4d5ac5a. Headless motion checks passed using native Godot touch events.

Recovery fix ac7c52a. npm test passed 50 with one Windows skip. Both phone cases and all four desktop E2E cases passed.
