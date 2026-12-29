# iPhone Now Playing

Base ed22da8be96450ef330746dcaf5ebb06854c12eb on codex/iphone-background-listening. Build 1.0.1 already uses the original bundle ID on this phone. The trial branch's preset still names the deleted second app. Restore the original identity in source. No data migration or one-way change. Roll back by reinstalling the prior signed code with the same identity and a new build number.

Apple's WWDC22 session 110338 requires a nonmixable session and at least one remote command handler. Use MediaPlayer directly with the existing AVAudioPlayer. Keep the single existing lifecycle and the same audio worker. Register only for the audible session. Use fixed local metadata and the app icon. Pause, stop and toggle end the one-shot session. Do not offer play, seek or skip. Guard against stale callbacks, duplicated targets and races between notifications, the main thread and worker. Avoid synchronously calling the main queue while Godot may join the worker. Account for activation failure and restore foreground mixing on exit.

## Phased Tasks

### 1. Check iOS eligibility
- [x] Within ten minutes, probe the installed iOS SDK and a disposable simulator with the actual playback category, commands, artwork and metadata. Require successful activation, metadata and mixing restoration. If unsupported, stop and reassess. This cannot prove system UI visibility.

### 2. Add system controls and update the existing app
- [ ] Update experiments/iphone/listening.h and the export/build scripts. Use the current track and icon, switch playback policy for the active session and clean up through its existing end path. Set the original bundle ID and build 1.0.2. Update docs/iphone.md.
- [ ] Add a repeatable native check for metadata allowlist, control termination, ordinary mixing, repeated sessions and teardown. Run npm test for the branch and check the signed build including its audio mode and artwork. Preserve the existing foreground and encrypted background regressions.
- [ ] Install over the original app, confirm the identity and run .docs/tests/test-iphone-now-playing.md on the paired phone. User observation is required for system UI and audible output. Do not collect private Lock Screen content.

## Evidence

AR risk: non-low — in-place signed update, system media controls for private audio and exclusive playback.
AR review round: 1; reviewer: new
AR passed: no blocking architecture flaws

A disposable iOS 26.5 simulator process verified exclusive playback activation, a Pause target, PeekPal icon and title readback, clearing and restoration of mixing. The signed screen remains a separate device check.
