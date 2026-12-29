# Recover audio sessions on the existing listening thread

The blanket end-on-interruption rule is superseded by iphone-call-resume. Stop and headphone removal still end the session.

Base d978955bcf58c3ce818384f3d8bc364e4fb6b853. The existing worker ends the native player for every socket or HTTP error. Keep one player and one worker, with live, recovering and ended states. No one-way changes. Roll back by rebuilding the base with the same team. The tag is local only. Recheck origin before replacing the local candidate.

## Phased Tasks

### 1. Recover authorized live input

- [x] Probe the existing Mac reconnect greeting and Relay response with disposable fixtures first. Require pinned reauthentication, a new mirror subscription and a way to distinguish fresh snapshots without changing the server. Stop for redesign if unavailable.
- [x] Hand the worker an in-memory snapshot of the existing pin, local address, token and eligible Relay credentials. No scene tree calls. In listening.gd bound each nonblocking reconnect, retry with capped delay, reuse the existing Mac protocol. Try direct before fallback for direct loss. Relay loss retries Relay. Stay on a recovered route. Invalidate stale fallback if Mac changes grant. Clear speech and replace metadata on a gap. Stop cancels even mid-request.
- [x] Classify Relay transport failures, stale data and server outages separately from denials, malformed data and redirects. Authenticate only to saved origin. Rebaseline with advancing sequence and skip initial voice. Keep deadlines monotonic across unsuccessful responses. Limit recovery to 300 seconds. No background discovery.
- [x] Exercise direct drop and fresh speech, Relay interruption and Wi-Fi fallback, mute, stale snapshots, cancellation, timeout and refusal. Use disposable loopback fixtures and controlled time for long limits. Preserve prior tests except the superseded disconnect outcome.

### 2. Deliver and verify

- [x] Align the listed living docs and candidate notes, including mobile data, privacy and recovery limits.
- [x] Run npm test for this change, then the story E2E spec. Stage, sign, verify and install over com.yysun.peekpal.demo using the prior team and build. Check installed identity. Record physical listening separately from automation.
- [x] Verify combined idle publishing and phone recovery for Node and Sites. Recheck release gates test:all and test:e2e before finalizing the revised candidate. Keep remote unchanged pending approval.

Risk is stale or unauthorized speech during a mid-line outage. Verify access denial stops, current content only and bounded recovery. A lost direct socket cannot distinguish a silent Mac shutdown from a network failure. Use only a previously granted relay with independent authorization.

## Evidence

AR risk: non-low — locked playback can switch authenticated routes.
AR review round: 1; reviewer: reused
AR passed: no blocking architecture flaws

The pre-change direct and relay probes passed. The Mac supports pinned login and mirror subscription. The Relay sequence advances on heartbeat. The original relay fixture replaced HTTPS with HTTP, so the recovery tests now exercise TLS with a disposable local certificate.

Milestone c5dd497 passed the targeted recovery probes. The owner added the concurrent Relay demand change to the release. Merge 662d1e0 brings in 32719f6. An idle snapshot should wake the publisher, even for muted viewers. Include the new relay suites in validation.

CR risk: non-low — recovery spans authenticated routes.
CR review round: 1; reviewer: reused
CR blocked: Relay retries forget the last accepted sequence and can replay stale speech. A recovered Relay session can also switch back to Wi-Fi without reopening the app.

AR risk: non-low — authenticated recovery now interacts with idle Relay publishing.
AR review round: 2; reviewer: reused
AR passed: no blocking architecture flaws

CR risk: non-low — stale speech and route changes affect locked playback.
CR review round: 2; reviewer: reused
CR fixed: retries retain the accepted sequence and stay on Relay after handoff; rerun result passed

CR risk: non-low — native Stop must also cancel active speech.
CR review round: 3; reviewer: reused
CR blocked: the additional native cases stopped voice before every shutdown, dropping active speech coverage.

CR risk: non-low — native shutdown must stop speech and clear media controls.
CR review round: 4; reviewer: reused
CR fixed: restored active-speech shutdown coverage and added separate reconnect cases for Stop, interruption and output removal; rerun result passed

Milestone 7378cb4 passed 45/45 selected tests after a swipe assertion and a Godot timeout under concurrent build load. The first combined idle test timed out at 8 seconds. Its fixture now allows separate five-second publishing and speech heartbeats. Targeted direct plus TLS recovery and the combined rerun passed. No runtime timeout was extended for the test. The simulator passed both active speech and reconnect shutdown checks. Packaged audio passed from the staged Mac extension directory with 21 tracks. Signed in-place installation and installed bundle inspection passed. The owner confirmed uninterrupted music and new voice after switching off Wi-Fi with the phone locked. The five-minute limit used controlled time. Headphone loss and Stop during reconnect used simulator events.

Release gates on 7378cb4 with Relay demand integrated passed. The app suite passed 90 tests and skipped one native Windows test on macOS. All four E2E views passed. Web tests passed 90 viewer and eight Relay tests. The installed build uses the original com.yysun.peekpal.demo identifier, version 1.0.0, build 1.0.3. No public push or Relay deployment.
