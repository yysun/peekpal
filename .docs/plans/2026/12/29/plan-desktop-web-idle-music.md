# Desktop and web idle music

Base a4ec951546aaa57a58ecdfde44e6fde609c52ec0. Non-low risk because two playback implementations must agree, the iPhone already owns its fade and live HTML is distributed separately. Use one monotonic envelope for Godot shared with the phone and a matching Web Audio implementation. The Mac host persists across view switches. Use live activity independently of track mood, which also reflects flying home, and independently of a question plane. Keep the existing replay mute. Live browser updates already carry the active counts, so neither server nor permission changes are needed.

The existing players support dynamic gain and controlled clocks. No new feasibility dependency, storage change, one-way change or deployment. Reverting source and generated HTML restores the previous behavior. Test in a disposable checkout with local fixtures and headless Godot. Use the existing audio test harness to inspect Web Audio gains and check the generated bundle. No external accounts or public content needed.

## Phased Tasks

### 1. Match the native fade in all Mac views

- [x] Share the iPhone fade calculation with the Mac. Drive music alone from live turns, including overlap, quiet work, manual shows, turn expiry and switches between views.
- [x] Test the actual desktop player under controlled elapsed time in the packaged Godot host. Retain phone checks.

### 2. Apply the same rule to the live browser

- [x] Use accepted live counts and elapsed time for the web music level. Compose with narration ducking and controls. Keep automatic track selection, demo and assets intact.
- [x] Exercise the browser music path with controlled time and relay fixtures, build the private page and check the generated output.
- [x] Document behavior and exceptions in the identified guides and Unreleased notes.

### 3. Verify delivery

- [x] Run npm test for branch-selected files and execute the scenarios in .docs/tests/test-desktop-web-idle-music.md.

## Verification record

AR risk: non-low — shared playback code must preserve iPhone, Windows and public demo behavior.
AR review round: 1; reviewer: reused
AR passed: no blocking architecture flaws

Exercise a short native turn between frames and a reconnect during a rise. Only LIVE browser updates signal changes in work.

Milestone b7a71cc shares the Godot gain calculation and applies it once on Mac. Packaged view checks passed (7/7), including all four views, replay, control and activity transitions. Phone regression coverage remains in the branch run.

Milestone 3040249 adds the live-only gain and regenerated private viewer. The first web fixture omitted a run ID, which the real relay supplies. After correcting the fixture, all ten audio tests passed. Build changed only plane.html among generated assets. The browser tests use the Web Audio harness rather than physical speakers.

CR risk: non-low — shared music controls must preserve iPhone gain, browser speech ducking and replay silence.
CR review round: 1; reviewer: reused
CR passed: no major findings

The repository test selector includes every app check for common/host.gd, plus web checks for the hosted viewer. No window drawing changed.

Browser check in the ChatGPT in-app browser used the current live event adapter and soundtrack with an isolated constant signal and OfflineAudioContext. At simulated 0/122.5/125/302.5/305/310/312.5/315 seconds, the rendered values were 0.64/0.48/0.32/0.176/0.032/0.032/0.336/0.64. All eight matched, including work starting at 310 seconds. The temporary tab and server were closed. Static checks confirmed the generated live HTML wires the fade to soundtrack gain and the demo build excludes the schedule. Music and cue assets are unchanged.

TT and ET passed. npm test selected all 42 files, 194 passed, zero failed, one Windows-only deployment test skipped on macOS. Used its packaged host and browser audio checks for the four scenarios, plus the separate live build, artifact inspection and in-app Web Audio check above. The suite included all four desktop live flows and both agent fixtures, headset-independent audio, phone handoffs, TLS Relay, demo and playback. No production deployment, listening through speakers, or physical phone retest.
