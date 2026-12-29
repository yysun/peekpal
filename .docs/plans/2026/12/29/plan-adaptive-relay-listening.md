# Adaptive Relay listening

HTTPS speech pickup is superseded by binary-relay-voice. The event-only Mac publishing and quiet-state rules still apply.

The final decision uses WebSocket notices on both servers and HTTPS for announced audio. The timed HTTPS experiment and mixed-version requirements below are superseded by the owner’s socket decision and Node extension.

Original baseline b50aeca6c0b3a7bb7cfdd4cc95bdc3d80ad5108a. Non-low risk due to authenticated polling, battery use, audio continuity and deployment. Reversible client and Worker, no migration or new retained audio. One phone request can wait while the Site reads the existing latest snapshot at 320 ms intervals. Server reads continue. Initial Mac unchanged constraint superseded by the user’s request for event-only publishing. Roll back each side independently with the prior Worker or signed build.

## Prior work and evidence (heartbeat policy superseded by the event-only plan below)

### 1. Keep quiet listening live

- [x] Opt into bounded waiting only on authenticated background Sites voice requests after priming. Keep fast reads during speech, setup and recovery. Reduce unnecessary listener-loop wakeups while waiting, bound response deadlines and keep Stop responsive. Old servers ignore the hint.
- [x] In web/relay/src/worker.mjs hold only eligible GETs for the same run without audio. Check immediately, then at the normal speech cadence for up to five seconds idle or one working. Return on speech, activity or story changes, cancellation, stale data, run change and impending lease expiry. Use the ordinary filtered response and refresh leases only for a real viewer.
- [x] Exercise the Worker and native background path with isolated fixtures for both sources. Cover pending and already available lines, cursor continuity, bounded requests, legacy and muted behavior, abort, timeouts and unchanged expiry. Update living guidance and Unreleased notes.

### 2. Verify and update in place

- [x] Run npm test and the fixtures in .docs/tests/test-adaptive-relay-listening.md. Build the staged iPhone and private Worker. Verify the release identity and deployment inputs.
- [x] Deploy to the approved existing owner-private project. Verify the production Worker with read-only checks without collecting private content. Install and verify the signed app in place. Keep the previous build available.

AR risk: non-low — authenticated polling, live audio continuity and private deployment
AR review round: 1; reviewer: reused
AR blocked: the plan does not protect or verify publisher lease continuity during repeated idle waits.

Cap each hold at the earlier of watchUntil or listenUntil minus 6 seconds. At that boundary return the current sample and renew leases below 6.5 seconds once on the real response. This leaves the publisher a five-second heartbeat plus margin. No extension on internal checks or aborted waits. Keep ordinary 6-second thresholds and 12-second TTLs elsewhere. A skewed heartbeat fixture checks both publisher clocks during successive idle waits, delivery after a renewal, and expiry after cancellation. Measure request counts and thread wakeups with the same clock assumptions.

AR risk: non-low — authenticated polling, live audio continuity and private deployment
AR review round: 2; reviewer: reused
AR fixed: capping waits against both leases preserves a full publisher heartbeat plus margin. The revised fixture checks skewed renewals, first-chunk delivery, expiry after cancellation, requests and wakeups. No blocking architecture flaws remain. Rerun result passed.

Implementation timing refinement. At 5 s plus a 320 ms phone gap, a lease still has 6.68 s. Renew below 7.5 s on real opted-in reads so one full idle wait usually suffices instead of needing a short follow-up to reach 6.5 s. Keep the 6 s hard limit for both leases and the 12 s maximum. Also check that the Mac can go idle again after the last viewer leaves.

SA follow-up. Use the previously accepted run and sequence as the wait condition. Reply to any new sequence (including a heartbeat) instead of adopting changes between GETs as an idle baseline. Renew once on arrival of an authenticated read, before waiting. Internal checks never grant or extend either lease, even when a disconnect signal is unavailable. Keep the 7.5 s renewal threshold for this opt-in and end holds with at least 6 s left. This supersedes the response-time renewal above. Use the ordinary filtered data from the first changed snapshot. No changes to the publisher or retention.

AR risk: non-low — authenticated polling, lease timing, live voice and private deployment
AR review round: 3; reviewer: reused
AR passed: no blocking architecture flaws

SS milestone 7580971. Four Worker checks passed on isolated SQLite. The final skewed clock fixture used 8 phone requests in the first 30 seconds including setup with simulated latency. The previous 320 ms timer would start 94 requests with no latency or 72 with the same 100 ms transport. The real headless listener over loopback TLS held for five seconds and checked playback 62 times during the first five seconds (previous 20 ms loop up to 250). It delivered a two-byte first line and the next nine PCM chunks byte for byte. Existing TLS call, reconnect, revocation, fallback, muted and Stop checks passed. These are network and scheduling proxies, not a physical battery measurement.

CR risk: non-low — authenticated long polling, lease timing, live voice and private deployment
CR review round: 1; reviewer: reused
CR passed: no major findings

The staged scripts match the reviewed phone sources. Godot 4.8 packed the project. Xcode signed com.yysun.peekpal.demo, version 1.0.0 build 1.0.3. Strict signing verification, previous team match, audio background entitlement and provisioning check passed on the Mac. The installed app showed the same identifier and versions before install. The approved owner-only Site was at version 29. Only src/worker.mjs changed in its checkout. node build.mjs --push and the artifact validator confirmed the Worker, manifest, icons and 21 recordings.

Initial selected run passed 67/68. The TLS case expected a full five-second idle hold but started the 12-second synthetic leases before launching Godot, allowing load-dependent startup time to consume the margin. Start the fixture on the primer request, keep the full five-second assertion and record actual server wait. The skewed clock and expiry checks remain separate.

## Phased Tasks

### 1. Remove periodic Mac uploads without losing the next headline

- [x] Mark event-only snapshots on the existing authenticated POST. The owner waived negotiation. Upgraded Mac sends filtered changes while sharing regardless of audience, unchanged content generates no periodic upload. Keep access controls on existing endpoints. Reuse the current single snapshot with private mode metadata in the relay. No new table or keys. Stop clears, access and competing writer checks remain intact.
- [x] Return a quiet packet containing run and sequence but no payload after silence. Distinguish it from a cleared or unreachable feed. Hide expired content, let authenticated quiet voice reads renew only short speech demand. Use the final socket protocol even when quiet and avoid returning older changes. Node and Sites keep their access checks. No permanent history.
- [x] In the browser and native foreground and background, use Waiting for updates, keep listening and accept the first change. Keep stale, muted, call and network failure handling. Keep the local music scale linked to actual work. Let the Mac check listener demand on the first new headline POST before sending PCM. If muted, defer remote-only synthesis until that reply. If already playing locally, hold the bounded beginning in memory only. Drop replaced, canceled, expired and mismatched lines. No new user settings.
- [x] Test changed and unchanged publishing, demand following long silence, same-sequence quiet transitions, ordering, consent, expiry and access. Mixed-version compatibility was waived. Update listed documentation.

### 2. Verify changes and deliver

- [x] Run selected tests and the updated scenario file. Build and verify the Site package and signed iPhone, preserving identities.
- [x] Update the existing private Site and install on the original iPhone. Check published version and installed identity. Preserve previous builds. No remote GitHub push. If the Mac has an active viewer, identify its launcher before considering restart.

This change is reversible with the prior app and Worker. A new marker inside the private single-row snapshot must be filtered before replies. During a downgrade clear sharing before switching back. Older protocol paths retain their own liveness behavior. No one-way migration. No active viewer list. Validate the first real Mac update after silence using headless fixtures with local synthetic voice. No live personal content or paid service calls.

AR risk: non-low — publishing without viewers, speech consent, stale-data privacy and mixed-version rollout
AR review round: 4; reviewer: reused

The single-row design is feasible. Preserve Node’s 15-second deletion of private activity and PCM by retaining only quiet metadata and unexpired demand after cleanup. Verify that a quiet read primes both decoders without replaying old speech, and that delayed same-run writes cannot resurrect expired content. The updated scenarios cover the main failure paths.

AR passed: no blocking architecture flaws

Event messages controls words on screen. Keep the current reader, local display settings, phone projection and anonymous relay cues unchanged. Verify disabled words and continued counters. The owner approved restarting just the running development window after verification with the same project and view.

SS milestone a205fba. The headless desktop, automatic Sites access and phone paths passed. The new and existing Worker, voice and TLS cases passed 31/31 including the expired snapshot primer. 64 listener checks during the first five seconds.

CR risk: non-low — event-only publishing, private speech demand and listener transitions
CR review round: 3; reviewer: reused
CR blocked: quiet transitions can cause false reconnection, cold joins can miss idle fades, and muted Macs can lose the first eligible spoken headline.

Correct the transition by distinguishing a quiet cursor from the same live sequence. Begin idle fade on an unknown quiet baseline only. Preserve known busy work. While synthesizing an eligible headline only, recheck a live lease near expiry before the first sound, never extend demand locally. Add focused regression tests for these boundaries.

SS corrective milestone dc7f55d. 44/44 focused cases passed, including a GET at 10.22 seconds, the first heard chunk after quiet over TLS, stopped and renewed warm-up, cold idle levels and active work. The listener checked 64 times during five seconds, with the server holding the unchanged response 5001 ms. Signature, matching staged scripts, original team, background audio and unchanged version verified. Site artifact validation passed and the only Site paths changed are public/plane.html and src/worker.mjs.

During verification the owner reported stale headlines on main. The reader and publisher were active. The selected local headline service was unreachable. After owner approval the existing local service was restarted, fresh local stories were logged and the owner heard the result. No change to headline settings or code.

CR risk: non-low — event-only publishing, private speech demand and listener transitions
CR review round: 4; reviewer: reused
CR fixed: the quiet transition returns immediately, cold joins start idle fades while preserving known work, and slow first-line synthesis rechecks expiring demand without extending consent locally. All 44 focused checks passed; rerun result passed.

The original private Site v29 accepted an authorized WebSocket upgrade and sent a frame in a separate test. This confirms the endpoint, not the transport of any specific browser session. The browser can request this socket with speech off. Native Relay uses HTTPS, direct Wi-Fi uses WebSocket.

## Final Sites transport decision (supersedes timed HTTPS notification waits)
Base b50aeca. Before switching, the prior build passed 131/132 selected cases. The unrelated slow swipe assertion passed alone. The signed polling build was never deployed. The owner then chose WebSocket-only notifications on private Sites for both native iPhone and browser, including voice. Self-hosted Node and direct Wi-Fi stay compatible. A live authenticated upgrade received a frame from the existing Site. This architecture replaces the polling change in the final tree.

### Phased Tasks
- [x] Preserve event-only publisher, quiet transitions, settings and grant tests. Remove the unused timed HTTP wait path. Add an opt-in notification format to the existing read-only Site socket. Use one initial event then current changes with a voice line identifier and no PCM. Keep owner gateway and origin checks, authorize a short voice grant only while a listening socket is open. Preserve legacy stream and HTTP readers. Use bounded Worker reads, faster during speech, slower when quiet. Renew the socket without losing the audio cursor. No durable service or new credentials.
- [x] Use an authenticated WebSocket with the existing bare authorized Site and custom header for iPhone, same-origin browser socket for Sites. Share native transport between foreground and background. Maintain bounded response sizes, timeouts and reduced idle wakeups. Keep one HTTPS voice pickup at a time, coalescing newer notices. Reject stale, mismatched and canceled replies. Never derive display updates from audio or access probes. On outage reconnect with backoff, keep local music per existing gap rules and skip missed speech. For declined socket upgrades, check access only when needed, no redirects or HTTP feed. Preserve direct Wi-Fi. The Node extension below supersedes the original Node exception.
- [x] Verify revised scenarios with synthetic voice, isolated storage, real native TLS and browser entry tests. Update living docs. Run npm test. Rebuild and validate before updating the same owner-only Site, original phone and watched Mac main checkout, no public push. Verify deployment and installed identities.

AR risk: non-low — authenticated WebSocket delivery, speech consent, cursor continuity and coordinated deployment
AR review round: 5; reviewer: reused

Reusing the Site socket for notices and HTTPS for announced audio is feasible. Verify planned socket renewal mid-line preserves the cursor, while an actual interruption skips missed speech. Test that canceled pickups cannot restore audio after mute or Stop, and that denied upgrades never trigger HTTP feed polling. Keep Node on its existing transport.

AR passed: no blocking architecture flaws

### Node transport extension
- [x] Extend the same notice format and socket-only client path to Node. Reuse the same renderer and native listener for both hosts. Use Node push after publish, with the existing server timer to maintain speech demand for open listening sockets. Preserve legacy routes for older clients. Validate browser session and exact Origin or the paired native read grant, never publisher access. Recheck before each frame, on renewal, revocation and publisher changes. Use the established HTTPS voice cursor, never deliver activity through it. Test both in the real Godot and browser paths. This supersedes the Node exception above.

AR risk: non-low — persistent socket authorization, speech consent, revocation and cross-server compatibility
AR review round: 6; reviewer: reused

Reuse Node’s existing push and timer paths. Bind native sockets to the authorized publisher, run and read grant. Recheck before delivery and demand renewal so replacement or revocation cannot expose another workspace. The revised tests cover both servers, denied upgrades and legacy endpoints.

AR passed: no blocking architecture flaws

The owner removed the compatibility requirement. Eliminate heartbeat/watch code on Mac and watch renewal on servers. Use event-only for ready publishers. Keep existing auth, pairing and unrelated display schema validation. Old endpoints do not justify any polling fallback in new clients. Use the same socket envelope for both servers.

AR risk: non-low — coordinated transport rollout, persistent authorization and speech consent
AR review round: 7; reviewer: reused
AR passed: no blocking architecture flaws

Keep the one-way event marker on published rows to distinguish an actual quiet cursor from a pre-update stale snapshot. No negotiation.

SS milestone a76c87b. One secure socket path for both native modes, the browser and both relays. Integrated Godot test over WSS and HTTPS saw 5635 ms without a GET, then the two-byte opening line and nine half-second chunks in order across a planned socket renewal. 63 idle loop checks in the first five seconds. Zero notification GETs. The voice-off and voice-on sockets, grant expiry, denial, fallback from Wi-Fi, direct recovery, muted voice, calls and Stop ran on isolated fixtures. A malformed browser test packet omitted its roster. The corrected fixture passed. The restart test now uses the newly assigned loopback port and passed, including denied and revoked socket access. Verified package signature, audio background mode, staging and the installed app identity. Private Site build, manifest and icons passed artifact validation. No polling build installed.

CR risk: non-low — persistent socket authorization, speech consent, audio continuity and coordinated rollout
CR review round: 5; reviewer: reused

Reviewed the full change and living docs. Both clients use sockets for updates. HTTPS is limited to announced audio and native access checks. Node rechecks grants before delivery, and quiet transitions, renewal, mute and revocation have focused coverage. The corrected browser and Node cases passed separately. Deployment and installed-device verification remain pending.

CR passed: no major findings

Additional isolated test for the owner’s two-listener question. For each server, connect the browser and phone, publish one synthetic five-chunk line, request from offsets four and one, and compare the shared last chunk. Close the browser, wait 12.5 seconds and publish another line. Both returned exactly one and four chunks, then all five for the remaining phone. Node used real local sockets and the Worker used its subscription entry point with a test socket. No user content.

SS milestone 0f8d391 updates the mute fixture to wait for a socket notice. The first socket selection passed 124/126. The previous audio fixture still expected polling, and the parallel local voice warm-up observed a second stand-in launch. Both affected suites passed 14/14 in isolation with the revised fixture and no production changes.

CR risk: non-low — authenticated socket delivery and speech consent
CR review round: 6; reviewer: reused

Only the audio fixture changed. It now verifies notification-triggered pickup, cancellation on mute, zero muted requests and a fresh cursor after unmuting. Both affected suites passed serially, 14/14.

CR passed: no major findings

## Verification and rollout

The final npm test run passed 126/126 across 27 selected files, with no skips in 112.5 seconds. The synthetic two-listener trial and the foreground and background socket checks above used isolated fixtures. The browser and native clients do not poll for activity. Node pushes on publish. Its one-second timer also checks authorization, refreshes active listening and expires stale data. On the Site, a connected quiet voice listener schedules a D1 read about every 500 ms to see updates from other Worker instances. Two listeners would generate roughly 14,400 checks an hour before latency and renewal. This estimate measures neither billing nor battery.

The owner-private Site moved from version 29 to 30 with the same audience and data. Only the Worker and viewer changed. The manifest and icons matched. The root served the previous bundle during propagation, then returned the expected socket viewer and volume controls. A read-only authenticated socket returned a live publisher and a valid notice with no PCM. No private text was recorded.

The signed app passed strict verification and matched the staged code, signing team and background audio mode. Xcode installed over the existing com.yysun.peekpal.demo and listed version 1.0.0 build 1.0.3 afterward. The prior installed build remains available. The running dev:godot watcher reloaded from local main. Its publisher, voice and speech scripts matched the reviewed sources. No public push, hosted Node rollout or release. Physical listening and battery use on the updated phone remain unmeasured.
