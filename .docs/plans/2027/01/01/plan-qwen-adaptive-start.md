# Qwen adaptive start
Base 59fc4d2a9508f5a5b12c28c908dbe081bf581f66. Windows Qwen produces 400 ms then 560 ms, then 960 ms batches. Earlier paired playback measured 0.86 s vs 2.28 s for fast lines. Concurrent generation left as little as 54 ms of margin with an unconditional short buffer. Use current-line timing without persistent calibration. No migration. Revert the playback change to roll back.

## Phased Tasks
### 1. Start local speech sooner without advancing Relay
- [x] In app/common/served_voice.gd admit a fast start at 960 ms delivered within 900 ms of the original request. Count queue and reconnect time here because a delayed synthesis status can arrive with PCM. Preserve the original synthesis clock and gate for slower lines and continue evaluating it for Relay after early playback. Isolate cancellation, hold and new lines.
- [x] In app/common/sites_voice.gd preserve the original publication threshold, including completed lines. Explain the distinction in docs/guide.md.
- [x] Exercise timing, engine and platform selection, mixed sources, cancellation and delayed Relay in tests/qwen-windows.test.mjs and tests/relay_phone.gd.
### 2. Protect playback after a slowdown
- [x] In served_voice.gd, after a line that took more than 90% of its audio duration to deliver, keep the conservative start until a completed line sustains that pace again. Measure from original submission to completion arrival, including queue delays so coalesced status and PCM cannot falsely show recovery. Ignore cancelled partial audio and keep no per-user data. Require the first 960 ms within the same 90% budget (864 ms) of the request. Cover recovery and the revised boundary in the fixtures and update docs/guide.md.
### 3. Let a slightly slower start catch up
- [x] Add one more check in served_voice.gd at 1920 ms of audio within 1728 ms of submission, using the same 90% rule. Retain the 960 ms check and the slow-line safeguard for both. Verify both sides of the second deadline, the previous slow line and the unchanged Relay gate in tests/qwen-windows.test.mjs. Update docs/guide.md.
### 4. Verify playback
- [x] Keep the original late-load case and repeat it after confirmed recovery and an observed early start. Measure actual buffered audio at each early start.
- [x] Run npm test for the change and check the story scenarios in .docs/tests/test-qwen-adaptive-start.md. Compare startup and skips on identical audio, including competing Ollama work. If gaps appear, tighten the fast gate and retest.

Milestone d841f74 implemented the desktop and Relay gates, fixtures and guide. The focused playback test passed. Full selected checks and GPU verification pending.

The first selected run passed 65 tests with 14 skipped. Paired playback then exposed a gap when Ollama started during a line and another when it began just after a series of slow lines. The first threshold trusted a fast opening even after sustained GPU pressure. Use the existing 90% pace convention for both checks. Keep the original baseline comparison, including the delayed workload. A new external workload after playback begins is inherently unpredictable.

Milestone fec1319 added slowdown protection and recovery. The focused timing and recovery test passed. Paired verification pending.

Two guarded trials had zero skips. One had two early starts, the other none. A slightly late first chunk can still be followed by sustained fast delivery. The 1920 ms opportunity was measured in the initial comparison and covers that case without relaxing either the 90% budget or the recovery condition.

Milestone 42a4b02 added the 1920 ms opportunity. Both exact boundaries and recovery passed the focused fixture.

The latest selected run passed 53 with 12 skipped. The paired trial covered both early thresholds. Scenario 7 exposed a new underrun under a forced workload transition. The user chose explicit opt-in to keep that risk out of default playback.

### 5. Preserve the old default and offer an explicit choice
- [x] Add a validated default-off boolean to settings.gd and a Windows Qwen-only Faster playback choice with a pause warning in settings_screen.gd. Wire startup, reset and preference changes in host.gd. Snapshot the option in served_voice.gd at submission. Keep other engines and Relay unchanged. Document use in docs/guide.md. Existing files require no migration and older versions can ignore the new key.
- [x] Cover the choice, persistence and reset in the settings fixtures, and original timing, opt-in and mid-line changes in tests/qwen-windows.test.mjs. Keep previous tests and their coverage.
- [x] Run npm test for the story and scenarios 8–9. Reuse earlier GPU comparisons for unchanged enabled behavior, including the recorded failure. Compare disabled playback with the original on the same audio under sudden load.

Milestone 3e8fc40 added opt-in and snapshotted each line’s selection. The headless settings and timing fixtures passed.

Windows npm test -- --since 59fc4d2 passed 136 with 32 skipped. Scenarios 8–10 passed, including identical default and control timing and skip counts. See the scenario record for both stress cases.

Mac exclusion superseded by qwen-mac-start. Windows behavior remains current.
