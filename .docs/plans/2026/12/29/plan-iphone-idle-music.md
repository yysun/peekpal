# iPhone idle music

Base 0347aa40e03e3c7556180b4023f878f4ff970c36. Non-low risk because foreground and locked playback have separate owners and a call can race with Stop. Keep one in-memory monotonic fade, handed off before starting the worker and recovered after joining. Use the existing direct turn lifecycle and accepted Relay activity counts. Keep gain changes local to music on existing players. No new service, timer thread, permission, schema or one-way change. Restore the previous signed build to roll back. The current player already accepts volume and runs a polling loop, so no new feasibility dependency.

## Phased Tasks

### 1. Music follows live work

- [x] Apply the shared fade in phone sound, foreground activity, direct and Relay listening. Adjust native player volume in place. Keep disconnect, call and explicit stop behavior.
- [x] Cover thresholds, transitions, handoff, activity sources and playback isolation with controlled time, phone fixtures and the native player test.
- [x] Update the identified playback guides, index and Unreleased notes.

### 2. Verify playback and install

- [x] Run npm test for this branch and the scenarios in .docs/tests/test-iphone-idle-music.md, including isolated native playback.
- [x] Check staged sources, exported audio, signing identity and original target. Install in place and verify the device listing.

## Review and evidence

AR risk: non-low — foreground and locked playback share timing across connection loss, calls and Stop.
AR review round: 1; reviewer: reused
AR passed: no blocking architecture flaws

Test loss during work followed by a fresh subscription with no remaining work. The new authenticated subscription replaces old turn handles. The gap itself leaves the last known state intact.

Milestone 29af378 implements the fade and tests. Both focused phone fixtures and the native simulator passed before the last controlled-clock test additions. Branch verification remains pending.

CR risk: non-low — reconnects can alter the fade shared by foreground and locked playback.
CR review round: 1; reviewer: reused
CR blocked: direct greetings could restart a rise or start an idle countdown before confirming an empty mirror. Replace connection-specific handles without disturbing the fade. The first pong follows the Mac's initial turn list in socket order and confirms an empty list.

The owner chose 5% of the selected Music gain after five minutes. This replaces the original one-fifth floor. At Music 40% the final gain must reach 0.02, preserving voice and effects. Recheck thresholds, mid-fade reversal, Relay and the exported pack with the revised level.

AR risk: non-low — reconnects and playback handoffs must preserve fade timing and independent audio levels.
AR review round: 2; reviewer: reused
AR passed: no blocking architecture flaws

Milestone d2606ef preserves timing until the Mac confirms its mirror and applies the 5% floor. Focused direct reconnect check passed before the level revision and updated native simulator checks passed. Final package and branch checks pending.

CR risk: non-low — handoffs and reconnects can change fade timing across active playback.
CR review round: 2; reviewer: reused
CR fixed: direct resubscription preserves the rise and waits for mirror confirmation before starting idle timing; rerun result passed

Final staged sources matched the checkout. Signed pack verified all 21 tracks and the native gain command. With Music 40%, sampled music gain at 0/120/122.5/125/300/302.5/305 seconds was 0.40/0.40/0.30/0.20/0.20/0.11/0.02. New work at 310 seconds yielded 0.02/0.21/0.40 over five seconds. Voice and effects held 0.40. Foreground and worker gain agreed at sliders 0, 1, 20, 40 and 100. The simulator verified uninterrupted native playback, separate PCM gain, call interruption and Stop.

TT and ET passed. npm test selected seven files with 45 passed and zero skipped. Paired direct and TLS Relay scenarios passed with both agents. Verified mid-rise foreground return against the exported phone with a simulated two seconds elapsed (0.172) and three seconds left, a question alone, fresh Relay work and deliberate disconnect. Native simulator checks passed, including Stop, interruption, voice and position. Verified signing, installed over com.yysun.peekpal.demo and confirmed the original version 1.0.0 and build 1.0.3 before and after. A subjective locked-phone listening trial and a real incoming call remain unobserved.
