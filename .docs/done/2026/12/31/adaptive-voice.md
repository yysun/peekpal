# Adaptive voice

## Summary

Qwen and Kokoro use one adaptive playback policy on both desktops. Windows can detect a separately installed Kokoro environment and run it through the existing local pipe service. Relay preserves the initial 1.5 seconds of audio and five overlapping chunks. Direct pairing and the phone protocol are unchanged.

## Verification

AR risk: non-low — playback timing, shared Windows workers and listener access.
AR review round: 1; reviewer: new.
AR passed: no blocking architecture flaws.

CR risk: non-low — shared voice service, playback timing and Relay compatibility.
CR review round: 2; reviewer: reused.
CR fixed: Mac fixture now checks three initial 24,000-byte chunks and four at completion, with matching cross-platform coverage for both engines; rerun result passed.

VR risk: non-low — shared voice workers, playback timing and Relay delivery.
VR review round: 1; reviewer: reused.
VR passed: all acceptance criteria complete.

1. Codex and Claude fixtures covered both engines and transport branches. Steady batches enabled earlier playback. Uneven output, short lines and cancellation retained their safeguards. Both retry paths reset timing.
2. Windows detected incomplete Kokoro installations and separated engine identities. Real Qwen and temporary Kokoro played English and Mandarin with zero reported skips. Test workers exited and temporary models were removed.
3. Headless Relay checks covered listener demand, three initial chunks, five-chunk overlap, foreground and locked playback, cancellation and Wi-Fi recovery. The existing protocol remains unchanged.
4. All plan tasks are checked. Settings, both READMEs, guides, web instructions, changelog and index cover the changes.

The 23-file selection passed the voice scenarios. Two intermittent setup failures passed separately. The focused run passed 27 tests with three skips. Native Mac and signed iPhone playback remain unverified.

## Notes

The complete selected run was not green. The first `npm test` had 71 passes, 24 skips and one automatic setup timeout on relaunch. The relaunch passed in isolation. The manual Site handoff passed in the focused phone and browser run but failed again on later runs including the main workspace at `tests/relay_phone.gd:277`. The diagnostic fixture reported a connection failure to the local approval gateway after both agents’ voice checks and return to Wi-Fi. Its cause remains unresolved. No approval checks or timeouts changed.

The voice runs used Godot 4.8 on Windows, an installed Qwen model and a temporary Python 3.12.10 environment with sherpa-onnx 2.0.4, NumPy 2.5.5 and the two Kokoro INT8 packages. Both temporary models and the test checkout were removed. The user's saved voice choice and private Site were left alone.
