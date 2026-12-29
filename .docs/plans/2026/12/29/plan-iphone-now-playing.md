# iPhone Now Playing

Base ed22da8be96450ef330746dcaf5ebb06854c12eb on codex/iphone-background-listening. Build 1.0.1 already uses the original bundle ID on this phone. The trial branch's preset still names the deleted second app. Restore the original identity in source. No data migration or one-way change. Roll back by reinstalling the prior signed code with the same identity and a new build number.

Apple's WWDC22 session 110338 requires a nonmixable session and at least one remote command handler. Use MediaPlayer directly with the existing AVAudioPlayer. Keep the single existing lifecycle and the same audio worker. Register only for the audible session. Use fixed local metadata and the app icon. Pause, stop and toggle end the one-shot session. Do not offer play, seek or skip. Guard against stale callbacks, duplicated targets and races between notifications, the main thread and worker. Avoid synchronously calling the main queue while Godot may join the worker. Account for activation failure and restore foreground mixing on exit.

## Phased Tasks

### 1. Check iOS eligibility
- [x] Within ten minutes, probe the installed iOS SDK and a disposable simulator with the actual playback category, commands, artwork and metadata. Require successful activation, metadata and mixing restoration. If unsupported, stop and reassess. This cannot prove system UI visibility.

### 2. Add system controls and update the existing app
- [x] Update experiments/iphone/listening.h and the export/build scripts. Use the current track and icon, switch playback policy for the active session and clean up through its existing end path. Set the original bundle ID and build 1.0.2. Update docs/iphone.md.
- [x] Add a repeatable native check for metadata allowlist, control termination, ordinary mixing, repeated sessions and teardown. Run npm test for the branch and check the signed build including its audio mode and artwork. Preserve the existing foreground and encrypted background regressions.
- [ ] Install over the original app, confirm the identity and run .docs/tests/test-iphone-now-playing.md on the paired phone. User observation is required for system UI and audible output. Do not collect private Lock Screen content.

## Evidence

AR risk: non-low — in-place signed update, system media controls for private audio and exclusive playback.
AR review round: 1; reviewer: new
AR passed: no blocking architecture flaws

A disposable iOS 26.5 simulator process verified exclusive playback activation, a Pause target, PeekPal icon and title readback, clearing and restoration of mixing. The signed screen remains a separate device check.

Milestone 0432ed9. Built 1.0.2, verified the signed team, bundle, audio mode and artwork, and installed over com.yysun.peekpal.demo. Only one PeekPal was listed. The owner confirmed the settings, both system surfaces and Pause. The native test passed repeated sessions and termination. The first selective run reported a Plane muted peak failure. All 13 Plane tests passed unchanged in isolation, then all 60 selected tests passed with 1.0.3.

CR risk: non-low — in-place update and system controls for private audio.
CR review round: 1; reviewer: reused
CR passed: no major findings

VR risk: non-low — in-place update, private system metadata and audio-session ownership.
VR review round: 1; reviewer: reused
VR incomplete: physical confirmation of second-session cleanup and restored foreground mixing is missing.

The owner deferred the second session to the automatic update. The one-shot selection is superseded by iphone-relay-voice. The native metadata and cleanup paths are unchanged across the two builds.

VR risk: non-low — system media controls and audio-session ownership.
VR review round: 2; reviewer: reused
VR incomplete: criteria 3 and 4 await the deferred second-session check for fresh controls, card cleanup and restored foreground mixing.

On 1.0.3 the owner confirmed automatic playback and the PeekPal card, a visible Stop control in place of Pause and no PeekPal card after Stop. The same handler accepts both commands. The saved Off setting survived a restart and the phone stayed silent when locked. The owner deferred actual Relay listening. Second-session foreground mixing was not separately confirmed. Simulator coverage includes restoring mixing, repeated sessions and stale callbacks.

VR risk: non-low — system controls and audio-session ownership.
VR review round: 3; reviewer: reused
VR incomplete: Stop cleared the card. A fresh session followed by foreground return still needs confirmation of card cleanup and restored mixing.

## Owner acceptance

The owner accepted all iPhone stories on December 29 and requested documentation, commits and a local merge into main. This closes delivery. Unchecked items above indicate limits of the recorded device evidence.

The owner confirmed the in-place upgrade, saved settings, media card and Stop behavior. The simulator exercised repeated sessions, delayed callbacks, interruption, removal of metadata and restoration of the audio mixing option.

VR risk: non-low — system controls and audio-session ownership.
VR review round: 4; reviewer: reused
VR incomplete: the owner confirmed card updates and Stop removal. Foreground mixing after a second session was verified in the simulator only.
