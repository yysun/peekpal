# Adaptive voice
Base aca9250a60f1143472f5c557cd2d44f31180a683. Include the existing uncommitted Windows timing changes in served_voice.gd and tests/qwen-windows.test.mjs. Concurrent cross-project-flights edits are unrelated. No one-way changes. The existing wire format and per-engine installations permit rollback.

## Phased Tasks
### 1. Confirm the Windows backend
- [x] Probe the existing voice_server.Kokoro adapter in isolated Python on Windows against the existing 24 kHz pipe framing, including the optional sherpa dependency in a temporary folder if obtainable. Confirm the installed Python and available local models before claiming native playback. If the adapter cannot run on Windows, revisit the plan before binding it.
- [x] Reuse voice_server.Kokoro and qwen_windows.py bridge, worker selection, cancellation, watchdog and queue. Separate per-engine pipe identity and retain old Qwen invocation. In served_voice.gd detect the optional Windows environment and models. Test selection, missing assets, isolation, framing and both languages. Do not change the user's voice preference or install models persistently.
Milestone c01f3f1 passed. The temporary Python 3.12.10 environment loaded sherpa-onnx 2.0.4 and NumPy 2.5.5 with both real INT8 packages. Four focused tests passed including Godot playback with zero skips for English and Mandarin.
### 2. Use one timing policy
- [x] In served_voice.gd apply the existing pending adaptive timing to both transports. Reset on retry or replacement. Check steady batches after startup, uneven generation, cancellation, queued starts, short complete lines and both agents in Godot. Keep native transports and system voice unchanged.
- [x] In sites_voice.gd share buffered startup, listener renewal and paced five-chunk overlap across platforms and engines. Exercise realistic sizes, delayed polls, short lines, no demand and cancellation in tests/relay_phone.gd and web/relay/tests/phone.test.mjs.
Milestone 5b5ce2a passed. The engine matrix and headless phone scenarios passed. Use a disposable local checkout based on aca9250 for the selected tests so the concurrent cross-project work and shared documentation edits stay separate.
### 3. Explain and verify
Milestone f74d652 updates only the reviewed voice documentation. The Mac viewer fixture now checks three initial chunks and all four at completion. The same two-second snapshot test passed headlessly on Windows for each engine.
- [x] Update Settings guidance and living docs named in REQ including optional Windows setup. Preserve other edits.
- [x] Run npm test and .docs/tests/test-adaptive-voice.md. Use temporary fixtures for unavailable platforms and report their limits. Remove temporary installs and verify process cleanup.

Milestone 0a66764 passed the voice scenarios in the isolated phone and browser run (27 passed, 3 skipped). The 23-file npm test selection passed the voice matrix. Two integration cases were intermittent. Automatic setup timed out at relaunch under load and passed separately. The manual handoff to the local Site also failed on repeat runs after both agents' foreground and locked playback and return to Wi-Fi had passed. The diagnostic copy reported a failed connection to the local approval endpoint. No timeout or guard was relaxed. Both real Windows engines played both languages with zero reported skips. No Mac hardware or signed iPhone playback was available.
