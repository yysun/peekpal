# Background listening on a paired iPhone

The blanket end-on-interruption rule is superseded by iphone-call-resume. Stop and headphone removal still end the session.

Base 48d413114cbcb1626ec09c3dc534745c3645d42d. Isolated worktree and branch codex/iphone-background-listening. Main deliberately deleted experiments in 537bc93. Recover only experiments/iphone from its parent here, where current tests and docs still target it. No merge, deployment over an existing install, or push. No one-way changes. Discarding the branch rolls back the trial.

Godot 4.8 stops rendering and Core Audio on focus loss (drivers/apple_embedded/os_apple_embedded.mm). A plist edit alone cannot help. Hand off only the existing authenticated socket to one worker at pause, never access the scene there. Stop and join before resuming normal discovery. iOS plays a real bundled track and cues with AVFoundation, and plays bounded live PCM. No silent keepalive. The Mac retires the connection after eight seconds without traffic or over 128 unacknowledged events. Acknowledge valid event IDs as consumed, without retaining payloads. The legacy Mac labels these receipts Drawn even when there is no frame. Keep the existing Mac protocol and filtering.

## Phased Tasks

### 1. Prove the local handoff is viable
- [x] Recover the trial on this branch. Bound the initial probe to one local headless peer experiment and a native compile within 30 minutes. Exercise an exclusively transferred encrypted Godot WebSocketPeer from a Thread for longer than eight seconds, including a new voice line, ping, and join. Compile the native audio path for arm64 iOS with the installed SDK. Stop and replan on thread errors, dropped peer, missed samples or unavailable native APIs. This only tests the handoff and SDK. Physical playback is the ET gate.

### 2. Listen once and return safely
- [x] In phone.gd and phone settings, gate an explicit one-shot action on direct local voice capability and nonzero music. Cancel on loss. Keep default suspension and foreground reconnect, retire pending voice and prevent overlapping readers. Implement the worker in app/common/iphone with bounded packets, timeouts, state, cue throttling, cancellation and mute handling.
- [x] In the existing phone extension and export scripts, package one music loop plus message and commit cues from the existing Ogg files using local FFmpeg at build time. Enable background audio and use native audio players for music, cues and speech, respecting interruptions and route loss. Stop and release all players and the peer on failure or resume.
- [x] Cover lifecycle and both sources with isolated headless tests using the real phone and Mac, a recording test sink and fixture sound. Update docs/iphone.md with controls, limits, verification status and build requirements.
- [x] Run npm test for branch changes, verify the exported iOS app with an unsigned device build including background mode and assets.
- [ ] Run .docs/tests/test-iphone-background-listening.md on a signed physical iPhone. Use a separate test bundle and isolated fixture Mac for the trial. Stop on missing output, leaking speech or a stalled link. No promotion without observed device evidence.

## Evidence

AR risk: non-low — native audio lifecycle, private live PCM and exclusive socket handoff.
AR review round: 1; reviewer: new
AR passed: no blocking architecture flaws

a9ef9dd restores the unmodified experiment from 537bc93^ on the isolated branch. Covered by the branch regression run below.

Phase 1 passed. A disposable test using tests/phone_voice_test.gd transferred the loopback TLS socket to a worker, stopped phone processing, waited nine seconds and received all 96,000 bytes of a new line before joining. No script errors. Xcode compiled relay_keychain.m with listening.h to Mach-O arm64 for iOS 15 using the iPhoneOS SDK. No device claim.

ee62042 implements the trial, settings, tests and phone guide. The isolated background test passed on macOS using Godot 4.8. It covers one-shot arming and cancel by touch, zero music, a nine-second gap, two source fixtures, byte-for-byte speech, cues, 150 receipts, reset, muted channels, a dropped link and a simulated interruption.

CR risk: non-low — private PCM handoff and concurrent iOS audio lifecycle.
CR review round: 1; reviewer: reused
CR passed: no major findings

An unsigned Release build for generic arm64 iOS succeeded using the trial build script with signing and installation omitted. The final Info.plist contained UIBackgroundModes audio and the distinct com.yysun.peekpal.listening bundle ID. The executable contained peekpal_listen and the pack contained all three m4a files. The headless test_export_audio.gd check passed all 21 foreground tracks and seven cues with DYLD_LIBRARY_PATH pointing to the staged .run/phone Mac extension. Without that path macOS cannot load the host library from an iOS pack.

An isolated iOS 26.5 simulator process exercised the native class with the three staged assets, music playback state, cue starts, silent PCM scheduling and stop, then an injected old-device-unavailable notification. It passed. This did not exercise the signed app, screen lock or physical output. For the device trial, sample Engine.get_frames_drawn() directly on pause and resume in the test build. Mac event receipts do not measure rendering.

VR risk: non-low — physical playback and private speech depend on iOS routing and suspension.
VR review round: 1; reviewer: reused
VR incomplete: signed-device verification is blocked.

Local evidence covers requirements 1 and 4, including touch cancellation, music mute, no automatic rearming, unchanged pairing, offline and relay tests, and legacy protocol fixtures. Requirements 2 and 3 remain open. Xcode lists the physical iPhone as unavailable. The next step is the signed trial in .docs/tests/test-iphone-background-listening.md. No install, promotion, DD or GC yet.

TT passed. npm test selected seven test files. The first run passed 43 of 44 while the desktop relay retry fixture timed out after two requests. That test passed unchanged in isolation, then the combined rerun passed 44 of 44 with no skips in 101 seconds.

## Owner acceptance

The owner accepted all iPhone stories on December 29 and requested documentation, commits and a local merge into main. This closes delivery. Unchecked items above indicate limits of the recorded device evidence.

The owner confirmed music continued on the locked phone. The direct Wi-Fi fixture covered a nine-second quiet interval, both agent sources, exact speech bytes, independent mutes, message and commit cues, 150 receipts and reconnect. The native simulator stopped playback on an injected output route change.

VR risk: non-low — private audio during iOS suspension.
VR review round: 2; reviewer: reused
VR incomplete: lock music confirmed. The 15-minute interval, five-minute gap without frames and physical headphone removal were not separately reported. Route loss was simulated.
