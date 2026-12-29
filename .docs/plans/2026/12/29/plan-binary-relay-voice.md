# Binary relay voice

Base 98fe0ae2eb76129e30e61b879ed326534fb09a64. The Mac already provides validated mono 24 kHz PCM as five overlapping chunks. Keep the existing store. On an explicit voice=2 subscription, send the event and PCM together so activity and speech cannot get separated across reconnects. A little-endian 32-bit header length precedes UTF-8 event metadata (run, sequence, line, first chunk, end flag) and up to 120,000 raw bytes. A short final chunk is allowed. Ordinary activity stays text. Skip duplicates per socket and again at playback across rotation. Continue serving the existing notice route during rollout. No new persisted formats or irreversible changes. Deploy server first. Prior viewer and app remain usable during rollback.

## Phased Tasks

### 1. Deliver audio on the current socket
- [x] Share bounded encoding across worker.mjs and http.mjs. Keep Node grants and origin checks, throttling, listener expiry and quiet transitions. Exercise the same wire format with isolated Worker and actual Node pairs. Verify authorization and overlap.
- [x] Update the shared iPhone relay listener and decoder, live.js and voice.js for binary data, keeping the native access check after failed upgrades. Preserve quiet loops, no mid-line starts, cancellation and volume. Test real Godot TLS and browser entry paths. Update guides, Unreleased notes and live bundle.

### 2. Verify and roll out
- [x] Run npm test against the base and the executable scenarios. Build and verify the signed native app and Site package, comparing identities before delivery.
- [x] Update the existing owner-only Site and verify served viewer, manifest, icons and connection. Install the signed app over the original and check installed identity. Record physical listening separately.

AR risk: non-low — binary framing, private speech authorization, cursor continuity and coordinated rollout
AR review round: 1; reviewer: reused

Use the existing 256 KiB Godot bound, verify a full window plus large metadata over TLS and reject invalid lengths. Retain the notice route for rollback.

AR passed: no blocking architecture flaws

SS a36418f. The Node server and Worker subscription use the same encoder. All three relay tests passed including two listening sockets, a muted viewer, disconnection and revoked read access.

SS d6d08a5. All 37 browser audio and relay tests passed. The native TLS integration passed using the shared Godot listener. After 5,531 ms quiet the trial received the two-byte line and nine full chunks exactly across renewal, including an overlapping frame and a five-chunk message larger than 128 KiB. The TLS fixture rejects any speech GET. The foreground and background tests covered both sources and both relay types. The live build and original signed iPhone build passed. Delivery pending.

CR risk: non-low — binary framing, bounded playback, authorization and renewal
CR review round: 1; reviewer: reused

CR blocked: browser playback does not enforce line completion or bounded cumulative speech.

Return to phase 1. Match the native 8 MiB limit and end marker in the browser, counting each new PCM chunk once, and verify recovery with a new line ID. Rebuild before browser checks.

SS ae209a0. Rebuilt the hosted viewer with matching line limits. All 13 audio tests passed including replay accounting, completion, overflow rejection and fresh-line recovery.

CR risk: non-low — binary framing, bounded playback, authorization and renewal
CR review round: 2; reviewer: reused

The browser now honors the end marker and limits each line to 8 MiB of new PCM, excluding overlap. The rebuilt viewer includes the fix. All 13 audio checks passed, including oversized-line rejection and fresh-line recovery.

CR fixed: browser completion and cumulative speech limits now match native playback; rerun result passed.

## Verification and delivery

- Final npm test -- --since 98fe0ae on ae209a0 passed 128 tests in 24 selected files with zero skips. Both server paths, listener pairs, revocation, malformed data, quiet periods, direct connections, call handling and recovery were exercised.
- In the in-app browser the built viewer reconnected to the isolated Worker subscription after the loopback server restarted. The viewer showed LIVE. Three binary WebSocket messages each produced a Web Audio buffer source with synthetic silent PCM. After mute the new connection received only text across another line. No HTTP API traffic reached the fixture.
- Compared the original Site files with the base. Only public/plane.html and src/worker.mjs changed in Site source 7ab3d15. Verified the packaged four install assets, 21 tracks and binary subscription. Deployed privately as version 33 over 32. Ordinary URL initially served the old script during propagation. Rechecked the ordinary URL, confirmed HTTP 200 with the exact new script, manifest and three matching icons and confirmed owner-only access. The original browser tab showed LIVE after reload. The live authenticated socket sent a valid header and 24,000 PCM bytes after five activity messages. No private contents captured in the record.
- Compared the staged native scripts with main, verified the signed Release app, installed it over com.yysun.peekpal.demo and checked Xcode reported the original identifier and build 1.0.3 before and after. No device listening, settings inspection or live call test after installation. Physical listening remains a separate check.
