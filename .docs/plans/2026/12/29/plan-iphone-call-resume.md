# Resume native music, rejoin fresh speech

Base da6fdb92c72b9a07edfe39e842fda1c81aed80e0. The current native observer calls end at interruption start. The worker also permanently stops when the player stops reporting playing. A paused AVAudioPlayer alone would strand the stream or replay buffered speech. Keep the existing player and worker, without any persisted state or one-way change. Reinstall the previous signed build to roll back.

## Phased Tasks

### 1. Preserve the active session through a permitted interruption

- [x] First probe on a disposable simulator. Confirm the staged music and native notification harness can pause and resume an existing player with AVAudioSession reactivation and observe its position. Check the SDK symbols for the connected iOS 27.2.1 device. Stop for redesign if unsupported.
- [x] In listening.h use system deactivation and resumption recommendation on iOS 27 and interruption begin/end with ShouldResume on older iOS. End for output loss, explicit cancellation, denial and media failure. Silence speech and cues, pause the player, redact the card and only resume the same live session. Cover delivery before the worker notices, callbacks after Stop, foreground return and repeated cycles.
- [x] In listening.gd let the worker distinguish interruption from end. Close the old feed, wait cancellably, then reuse pinned and Relay recovery with fresh speech and a post-call network deadline. No stale audio in the handoff race. No worker calls to scene nodes.
- [x] Extend native, direct and HTTPS Relay fixtures. Keep the existing terminal cases for real stops and denials. Check current and missed voice, muted listening and network retries without placing calls or using real account data.

### 2. Verify playback and update the signed companion

- [x] Update affected living docs and record system limits. Run npm test, then the matching E2E scenarios.
- [x] Build in Xcode, verify signing, app identity and packaged sound, install in place and inspect installed metadata. Offer an on-device call check and report any physical results separately from simulated results.

Apple guidance: https://developer.apple.com/documentation/avfaudio/handling-audio-interruptions. The available iOS 26.5 simulator can test legacy notifications and shared state transitions. Validate the iOS 27 path against SDK 27.3 and the signed device build. iOS can suspend the process during a long call or withhold a recommendation. No background keepalive or private call APIs.

## Evidence

AR risk: non-low — resumption must respect Stop and private speech.
AR review round: 1; reviewer: reused
AR passed: no blocking architecture flaws

The iOS 26.5 simulator paused the staged track at 2.185 seconds and resumed at 2.215 seconds after reactivation. SDK 27.3 and the device executable contain the new deactivation and resumption recommendation symbols. The signed iPhone runs iOS 27.2.1.

Milestone 571c14f passed the native simulator checks and the direct and HTTPS Relay integration probes. The signed 1.0.0 build 1.0.3 passed codesign and profile checks. The packaged audio test passed all 21 tracks. Device installation and subsequent bundle inspection confirmed the same identifier and build.

CR risk: non-low — automatic resumption must respect Stop and avoid replaying private speech.
CR review round: 1; reviewer: reused
CR passed: no major findings

TT passed all 45 selected tests on macOS. ET passed the native simulator scenarios including short and repeated interruption, loss of output and late permission. The paired Mac and HTTPS Relay fixtures passed with the same sources as the signed build. The direct fixture included muted recovery and controlled time beyond the previous five-minute expiry. The installed bundle was checked again after the tests. The owner deferred an actual incoming call. The iOS 27 delivery of a real call recommendation is still unconfirmed.
