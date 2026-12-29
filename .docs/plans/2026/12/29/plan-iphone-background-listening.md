# Background listening on a paired iPhone

Base 48d413114cbcb1626ec09c3dc534745c3645d42d. Isolated worktree and branch codex/iphone-background-listening. Main deliberately deleted experiments in 537bc93. Recover only experiments/iphone from its parent here, where current tests and docs still target it. No merge, deployment over an existing install, or push. No one-way changes. Discarding the branch rolls back the trial.

Godot 4.8 stops rendering and Core Audio on focus loss (drivers/apple_embedded/os_apple_embedded.mm). A plist edit alone cannot help. Hand off only the existing authenticated socket to one worker at pause, never access the scene there. Stop and join before resuming normal discovery. iOS plays a real bundled track and cues with AVFoundation, and plays bounded live PCM. No silent keepalive. The Mac retires the connection after eight seconds without traffic or over 128 unacknowledged events. Acknowledge valid event IDs as consumed, without retaining payloads. The legacy Mac labels these receipts Drawn even when there is no frame. Keep the existing Mac protocol and filtering.

## Phased Tasks

### 1. Prove the local handoff is viable
- [x] Recover the trial on this branch. Bound the initial probe to one local headless peer experiment and a native compile within 30 minutes. Exercise an exclusively transferred encrypted Godot WebSocketPeer from a Thread for longer than eight seconds, including a new voice line, ping, and join. Compile the native audio path for arm64 iOS with the installed SDK. Stop and replan on thread errors, dropped peer, missed samples or unavailable native APIs. This only tests the handoff and SDK. Physical playback is the ET gate.

### 2. Listen once and return safely
- [ ] In phone.gd and phone settings, gate an explicit one-shot action on direct local voice capability and nonzero music. Cancel on loss. Keep default suspension and foreground reconnect, retire pending voice and prevent overlapping readers. Implement the worker in app/common/iphone with bounded packets, timeouts, state, cue throttling, cancellation and mute handling.
- [ ] In the existing phone extension and export scripts, package one music loop plus message and commit cues from the existing Ogg files using local FFmpeg at build time. Enable background audio and use native audio players for music, cues and speech, respecting interruptions and route loss. Stop and release all players and the peer on failure or resume.
- [ ] Cover lifecycle and both sources with isolated headless tests using the real phone and Mac, a recording test sink and fixture sound. Update docs/iphone.md with controls, limits, verification status and build requirements.
- [ ] Run npm test for branch changes, verify the exported iOS app with an unsigned device build including background mode and assets.
- [ ] Run .docs/tests/test-iphone-background-listening.md on a signed physical iPhone. Use a separate test bundle and isolated fixture Mac for the trial. Stop on missing output, leaking speech or a stalled link. No promotion without observed device evidence.

## Evidence

AR risk: non-low — native audio lifecycle, private live PCM and exclusive socket handoff.
AR review round: 1; reviewer: new
AR passed: no blocking architecture flaws

a9ef9dd restores the unmodified experiment from 537bc93^ on the isolated branch. Regression checks pending.

Phase 1 passed. A disposable test using tests/phone_voice_test.gd transferred the loopback TLS socket to a worker, stopped phone processing, waited nine seconds and received all 96,000 bytes of a new line before joining. No script errors. Xcode compiled relay_keychain.m with listening.h to Mach-O arm64 for iOS 15 using the iPhoneOS SDK. No device claim.
