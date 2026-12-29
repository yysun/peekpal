# Native relay voice

Base 0432ed9 on codex/iphone-background-listening. The existing browser reads events=5 with X-PeekPal-Voice and a line.chunk cursor. The Mac publishes a bounded five-chunk window for a 12-second listener lease. Sites understands this. Node's phone grant forces events=4. Keep the browser, publisher and existing keys unchanged. The phone will cause the same live audio upload as a listening browser. Tell users this costs mobile data and how to mute. No migration. An optional local boolean extends the existing sound preferences. Reinstall the earlier signed app to roll back. Self-hosted servers need an update to enable voice.

## Phased Tasks

### 1. Verify bounded relay reads without a scene
- [x] Within ten minutes, probe Godot HTTPClient on a worker with a local fixture, body chunks, nonblocking cancellation and no redirect following. Require exact bytes and prompt shutdown. Reassess if the worker needs scene processing.

### 2. Deliver the live line to either player
- [x] In web/relay/src/http.mjs allow only the existing authenticated phone grant to request v5 with the cursor. Preserve original publisher, run, sequence, browser-origin and grant checks. Cover v4, unauthorized and revoked reads.
- [x] In app/common/iphone use one bounded cursor decoder for both modes. Validate current run, sequence, story and PCM chunk shape. Use the existing streamed sound in foreground and native command sink in background. Request only with positive Voice. Retain v4 fallback, cancel old requests on mute, direct takeover and session boundaries.
- [x] In remote.gd, listening.gd and phone.gd hand the worker only the approved origin and read header for the active relay, never a UI node. Use nonblocking authenticated HTTPS reads, no redirects, no disk cache, timeout, tight body cap and cancellation. Keep Wi-Fi first in foreground. Stop on dead feed, access loss, interruption or remote stop. Use the automatic default approved below.
- [x] Exercise real paired phone scripts against local Node and simulated Sites, both sources, both players, old feeds, privacy, mutes, stale and malformed lines and recovery. Update guides and build 1.0.3 in place.
- [ ] Run npm test, native control checks and .docs/tests/test-iphone-relay-voice.md. No production relay edits or changes to live Mac sharing. Real mobile routing and audibility depend on user observation and an existing voice-capable relay.

### 3. Replace the one-shot button on both routes
- [x] In experiments/iphone/phone.gd and app/plane/phone_settings.gd reuse the toggle. Default pressed. Store only explicit Off in .sound beside the existing levels, preserving Off on Forget Mac. Guard failed saves. Move native arm and asset loading to application pause immediately before handoff. Keep interruption handling and foreground mixing. Never arm on launch or network changes.
- [ ] Cover migration, restart, offline toggling, muted Music, opt-out, repeated sessions and cleanup with phone tests. Update phone guides. Run one signed build and combine the second-session check with the automatic on-device trial. No metadata changes.

## Evidence

AR risk: non-low — relay credentials, private live speech and cancellable background networking.
AR review round: 1; reviewer: new
AR passed: no blocking architecture flaws

A disposable worker on Godot 4.8 read exactly 48,000 bytes over chunked loopback HTTP, returned a 302 without following it and joined within 6 ms on cancellation during a stalled request.

AR risk: non-low — automatic playback on upgrade, saved opt-out and private relay audio.
AR review round: 2; reviewer: reused
AR passed: no blocking architecture flaws

Run the combined test and signed install after phase 3.

Milestone 7459c35. Direct encrypted audio after repeated exits and mute, Node and simulated Sites both delivered fixture speech in foreground and background. Simulator and build signing checks passed for 1.0.3. Broader tests pending.

CR risk: non-low — automatic private speech and saved opt-out across two authenticated routes.
CR review round: 1; reviewer: reused
CR blocked: `docs/remote.zh-CN.md:24` still says iPhone relay speech is unavailable.

Update that guide. Exercise an actual 403 while the worker plays, then a v5 response without flight and a successful v4 read. No app change.

CR risk: non-low — automatic private speech and saved opt-out across two authenticated routes.
CR review round: 2; reviewer: reused
CR fixed: corrected the Chinese guide and added revocation, legacy fallback and offline opt-out coverage; rerun result passed

npm test passed 60 tests in 15 selected files, zero skips. First fixture runs needed a temporary settings path, a wait for the previous connection to close and an opened Settings panel before simulating mute. No production behavior was bypassed. Godot 4.8 exported build 1.0.3. The signed package passed strict signature, application identifier, audio mode and artwork checks. The disposable iOS simulator passed test_now_playing.sh. Installed on the paired iPhone over 1.0.2, with one PeekPal listed afterward, same original bundle identifier. The development profile expires 2027-01-01 16:27 UTC.

The expanded direct tests passed the legacy, current and automatic cases. The relay fixture once timed out on browser pairing before the new scenarios. The unchanged isolated rerun passed with both Node and simulated Sites. Each received the expected 48,000 bytes in the foreground and in the native command sink. A simulated 403 ended background playback. A worker without v5 flight data fell back to a silent v4 view. Wi-Fi resumed. Duplicate, initial, gapped and invalid chunks did not replay. No live relay deployment or data was used. The owner has been asked to check actual sound, repeated sessions, foreground mixing and the persisted switch on the upgrade.

VR risk: non-low — automatic private audio over authenticated relays.
VR review round: 1; reviewer: reused
VR incomplete: criteria 3, 5 and 6 await physical confirmation of relay speech, Pause, preserved settings, persistent opt-out and foreground recovery on 1.0.3.

On 1.0.3 the owner confirmed automatic playback and the PeekPal card, a visible Stop control in place of Pause and no PeekPal card after Stop. The same handler accepts both commands. The saved Off setting survived a restart and the phone stayed silent when locked. The owner deferred actual Relay listening. Second-session foreground mixing was not separately confirmed. Simulator coverage includes restoring mixing, repeated sessions and stale callbacks.

The post-review combined npm test -- --since HEAD passed all four updated tests with zero skips, including the browser pairing case that timed out earlier. The guides now use the Stop label observed on this device.

VR risk: non-low — automatic private playback over authenticated relays.
VR review round: 2; reviewer: reused
VR incomplete: criteria 3 and 6 remain open. The owner confirmed automatic playback, Stop, card removal and persistent Off. Real Relay playback and foreground mixing remain unverified.

## Owner acceptance

The owner accepted all iPhone stories on December 29 and requested documentation, commits and a local merge into main. This closes delivery. Unchecked items above indicate limits of the recorded device evidence.

The owner confirmed voice streaming with Wi-Fi off and silent locking after restarting with Off saved. Paired Node and simulated Sites tests covered foreground speech, background audio, mute, access loss, legacy viewing and direct Wi-Fi recovery. The control update passed the 60 selected tests and the extended storage-failure touch test. Xcode installed it over the original app with version 1.0.0 and build 1.0.3 unchanged.

VR risk: non-low — automatic playback of private relay speech.
VR review round: 3; reviewer: reused
VR incomplete: the owner confirmed Relay speech with Wi-Fi off and silent restart with Off saved. Locked cellular speech was not separately reported. Background relay audio passed in fixtures.

### Saved control follow-up

The owner moved background playback out of Settings. Commit 7a475e6 uses the same saved choice in the tap-to-show row. The control works while disconnected and reports failed saves. The original iPhone app was updated in place after Wi-Fi returned.

CR risk: non-low — quick access to the saved opt-out for private background playback.
CR review round: 3; reviewer: reused
CR passed: no major findings
