# Native relay voice

Base 0432ed9 on codex/iphone-background-listening. The existing browser reads events=5 with X-PeekPal-Voice and a line.chunk cursor. The Mac publishes a bounded five-chunk window for a 12-second listener lease. Sites understands this. Node's phone grant forces events=4. Keep the browser, publisher and existing keys unchanged. The phone will cause the same live audio upload as a listening browser. Tell users this costs mobile data and how to mute. No migration. An optional local boolean extends the existing sound preferences. Reinstall the earlier signed app to roll back. Self-hosted servers need an update to enable voice.

## Phased Tasks

### 1. Verify bounded relay reads without a scene
- [x] Within ten minutes, probe Godot HTTPClient on a worker with a local fixture, body chunks, nonblocking cancellation and no redirect following. Require exact bytes and prompt shutdown. Reassess if the worker needs scene processing.

### 2. Deliver the live line to either player
- [ ] In web/relay/src/http.mjs allow only the existing authenticated phone grant to request v5 with the cursor. Preserve original publisher, run, sequence, browser-origin and grant checks. Cover v4, unauthorized and revoked reads.
- [ ] In app/common/iphone use one bounded cursor decoder for both modes. Validate current run, sequence, story and PCM chunk shape. Use the existing streamed sound in foreground and native command sink in background. Request only with positive Voice. Retain v4 fallback, cancel old requests on mute, direct takeover and session boundaries.
- [ ] In remote.gd, listening.gd and phone.gd hand the worker only the approved origin and read header for the active relay, never a UI node. Use nonblocking authenticated HTTPS reads, no redirects, no disk cache, timeout, tight body cap and cancellation. Keep Wi-Fi first in foreground. Stop on dead feed, access loss, interruption or remote stop. Use the automatic default approved below.
- [ ] Exercise real paired phone scripts against local Node and simulated Sites, both sources, both players, old feeds, privacy, mutes, stale and malformed lines and recovery. Update guides and build 1.0.3 in place.
- [ ] Run npm test, native control checks and .docs/tests/test-iphone-relay-voice.md. No production relay edits or changes to live Mac sharing. Real mobile routing and audibility depend on user observation and an existing voice-capable relay.

### 3. Replace the one-shot button on both routes
- [ ] In experiments/iphone/phone.gd and app/plane/phone_settings.gd reuse the toggle. Default pressed. Store only explicit Off in .sound beside the existing levels, preserving Off on Forget Mac. Guard failed saves. Move native arm and asset loading to application pause immediately before handoff. Keep interruption handling and foreground mixing. Never arm on launch or network changes.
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
