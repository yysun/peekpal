# Qwen Mac start
Base 294ced9c06a02c9e37f2ad259060331613ba1d15. Reversible local policy. No migration. Reuse served_voice.gd timing, status, per-request setting and recovery. Keep conservative can_stream running independently for sites_voice.gd. The Windows batches differ from MLX. Don't assume a fast opening protects the tail.

## Phased Tasks
### 1. Select a reserve on this Mac
- [x] Probe real MLX, Godot generator and telemetry with disposable synthetic data. Bound experiments to 30 minutes of model trials, no downloads. Use a private test socket, headless player and local Ollama. Restore original residency and context even on errors. Stop if playback or load cannot be measured.
- [x] Compare paired reserves under the four workloads per test spec. Check shorter codec-aligned intervals on matched inputs and seeds. Keep 0.4 unless a smaller interval improves actual playback without compromising throughput, continuity or original paths. Select the earliest reserve with headroom and no additional observed starvation under pressure, retaining conservative fallback and recovery. Tighten and retest if needed.
### 2. Offer the measured start
- [x] Update served_voice.gd, settings_screen.gd and docs/guide.md. Share the Qwen opt-in, completed-line history and original submission clock. Limit platform differences to measured thresholds. Verify both platform branches with tests/qwen-windows.test.mjs and settings fixtures, including both readers and preserved contracts.
### 2a. Keep the queue on its original clock for remote listeners
- [x] Before phase 3, exercise two queued live lines with a delayed direct listener. In speech.gd keep normal Mac timing if the live line is shared at first PCM, using the existing listener check, even when muted. A faster desktop drain can otherwise send voice.stop early. Leave Windows and remote transports unchanged. Document and cover with a speech fixture.

### 3. Verify delivery
- [x] Run npm test covering story changes. Check affected Relay, phone, speech and settings fixtures.
- [x] Run .docs/tests/test-qwen-mac-start.md including real final playback and cleanup. Record results and limits there.

Decision after phase 1. All 16 streams reached 800 ms by 668 ms, with at least 549 ms remaining before subsequent deliveries. All three reserves had zero missed fills. Use just two MLX batches by the existing 90% deadline (720 ms). Retain the original adaptive fallback. Smaller intervals delayed the first playable reserve in the idle series. Keep the worker unchanged. The concurrent interval samples confirmed this decision. Use an isolated worktree because dev:godot restarts on writes to app/.

3501fe0 implemented the player and queue guard. Focused cross-platform playback passed. The muted host fixture failed on the opt-in pass before the guard and passed with it. The initial paired verification led to phase 4. The follow-up user tuning guide is a separate documentation task after verification.

### 4. Reject a slowing third batch and verify again
The first verification pass invalidated the 800 ms decision. With Ollama unloaded, English long delivered 400/800/1200/1600 ms at 183/358/749/2181 ms. The fast player reported 71 missed fills and the original zero. Even a fixed 1200 ms reserve had a 232 ms wall-clock deficit despite zero reported skips. A 1600 ms reserve protects that line but averaged over one second during active generation. Supersede the earlier candidate with 1200 ms and test recent delivery too.
- [x] Keep the shared 90% rule and use the existing first 800 ms pace sample. Require 1200 ms by 1080 ms and the third batch within 360 ms of the pair. With no separate 800 ms observation or a late third batch use the usual adaptive rule. No new state. Keep queue and recovery checks, Windows and worker unchanged. Update fixtures and guide.
- [x] Rerun npm test and paired final scenarios including the stalled trace. Report misses and negative wall-clock margins.

6165fdb implements the 1200 ms reserve and recent pace check. The measured stall regression, selected npm tests and final paired hardware trials passed. See the scenario record for the intermittent test failure and the rejected candidate.
