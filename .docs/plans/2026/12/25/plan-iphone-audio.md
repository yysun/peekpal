# iPhone audio

Hold phone narration until the user finishes their voice server. Plane's music and effects already run locally. Only settings cross the authenticated connection for audio. No saved format changes, migrations or one-way changes. Roll back with the prior pair of builds. Risk is private speech or stale audio crossing a session boundary and contention with display updates.

## Phased Tasks
### 1. Initial feasibility, superseded by the voice server decision
- [x] Probe installed Kokoro and system speech to memory with a short benign line. Budget five minutes. Require nonempty PCM without files or text arguments. If system capture is unavailable, revisit architecture. Integrate the committed Mac voice feature ffeb779 in the iPhone worktree, retaining the single Mac presenter. Leave uncommitted parallel work untouched.
### 2. Initial implementation, superseded for speech by the voice server decision
- [x] Add a negotiated audio capability after mirror1 to common/iphone/mac.gd and phone.gd. Send current audio controls and changes from host.gd, replay no clips. Bound binary PCM and validate before playback. Drop stale, invalid or congested audio. Stop on cancel, reset and disconnect. Guard asynchronous synthesis across reconnects. Preserve existing pairing and older activity clients.
- [x] Use the same audio generated once for both players. Preserve standalone and replay paths. Add isolated tests of settings, replacement, cancellation, reconnect, legacy peers, malformed data and live speech. Run npm test and npm run test:e2e plus experiments/iphone/trial.py and projection checks. Update docs/iphone.md and docs/skill.md.
### 3. Verify on hardware
- [x] Build and install signed app over existing pairing. Exercise the real shortcut, music, effects, volume changes and reconnect. Leave narration off per user. Check acknowledgement, user hearing and FPS. Restore normal live operation.

### 4. Repair exported playback
- [x] The exported pck probe reproduced raw false, imported true and music ready false. Load imported audio in packaged builds. Keep loose desktop files. Check the exported player and iPhone mixer levels in a local diagnostic and ask the user to verify hearing. Preserve system volume. Fix review finding on stale speech with filtered replacement and clear. Wait for mix arrival in reconnect test before checking levels.

Negotiation uses the audio1 path plus paired mirror1 because the Godot subprotocol probe rejected mismatched versions. The existing Mac ignores paths. The new Mac checks the path before responding with audio. Both synthesis probes passed. Merge e098ed0.

- [x] User chose iOS Playback mode for PeekPal after both players registered signal but the phone was silent. Use Playback with mixing, preserve media volume and routing, and verify real output. Document Silent Mode behavior.

### 5. Keep music and engine working while the server is developed
- [x] The user explicitly asked to wait before streaming voices. Preserve the earlier experiment at 37411fc only. Remove the sending path, temporary speech renderer and related tests from delivery. Keep the verified phone build compatible and its receiver inactive by explicitly disabling speech in the negotiated mix. Verify that Mac voice changes cannot activate phone playback. Update docs and rerun affected tests, then restart the paired shortcut and verify unchanged sound.

## Evidence

- Initial local speech experiment and device playback fixes at 37411fc. Superseded the sender at f21da5f when the user asked to wait for the voice server. No live speech goes to the phone. Local speech test passed.
- The installed pack verified Playback, mixing and three imported tracks. The user heard both sounds. The signed phone rendered 1,795 frames in 60,028 ms. Isolating engine, music, mute and restored mix yielded output peaks of -39.6, -34.3, -200 and -20.6 dB. The normal viewer resumed without a code.
- TT ran 39 cases. The replay case hit the 30 s limit under load, then passed in 10.3 s without changing that limit. One Windows skip. ET passed 4/4. The projection check and trial passed.
