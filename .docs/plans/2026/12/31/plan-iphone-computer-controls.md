# iPhone computer controls
Base 8f936310808c845eda05843c3066b84076e9c783. Keep concurrent packaging, readback and earlier verification records separate.
923e4f3 — Three Windows pairing checks and phone settings passed after correcting the quiet snapshot fixture and avoiding intentional mid-handshake socket teardown in the loopback test.
## Phased Tasks
### 1. Predictable connection order
- [x] In hosts.gd, phone.gd and remote.gd, reuse last-success selection after Forget. Give saved LAN attempts priority over starting Relay. Keep browsing on native discovery even with pending, paused or quiet Relay. A local connection only replaces the current relay after authenticated success. Manual choices restrict all retries. Keep the legacy non-native lookup and relay resolver queue separate.
- [x] In phone.gd and phone_settings.gd expose Disconnect during saved search, clear attempts on pause and preserve explicit reconnect.
### 2. Wi-Fi detection
- [x] User steering adds immediate Relay without Wi-Fi. Expose an atomic tri-state Wi-Fi status via Apple's Network framework in relay_keychain.m and link the app and simulator. Use it in phone.gd, remote.gd and listening.gd. Skip the initial wait, keep failure backoff and locked host isolation, resume foreground local discovery on return. Validate with injected transitions and no outbound traffic.
### 3. Choosing a computer
- [ ] Use the existing iOS discovery callback for a scrollable touch picker on Connect and Pair another, with stable targets, legacy Mac support, cancel and retry. Bind selection to the advertised digest prefix where available, then verify the complete code. Retain the headless legacy test path. Keep offline flight available.
- [ ] Add local Rename in Settings. Write an optional nickname to the selected v1 file atomically, keep the platform/short ID available, guard against host switches, handle empty, duplicate and failed saves. Older readers ignore extra fields. No one-way changes.
- [ ] Update the living docs and changelog with the controls and behavior. Keep installer edits separate.
### 4. Evidence
- [ ] Extend pairing and settings fixtures with the scenarios below. Run npm test for affected changes and inspect failures. Use temporary homes, real encrypted loopback and injected discovery, with deterministic relay timing. Preserve both agents' existing tests.
- [ ] Run .docs/tests/test-iphone-computer-controls.md headless. Report signed Apple UI, Wi-Fi, keyboard and background checks separately as device-only limits.
