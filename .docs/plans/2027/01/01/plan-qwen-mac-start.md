# Qwen Mac start
Base 294ced9c06a02c9e37f2ad259060331613ba1d15. Reversible local policy. No migration. Reuse served_voice.gd timing, status, per-request setting and recovery. Keep conservative can_stream running independently for sites_voice.gd. The Windows batches differ from MLX. Don't assume a fast opening protects the tail.

## Phased Tasks
### 1. Select a reserve on this Mac
- [x] Probe real MLX, Godot generator and telemetry with disposable synthetic data. Bound experiments to 30 minutes of model trials, no downloads. Use a private test socket, headless player and local Ollama. Restore original residency and context even on errors. Stop if playback or load cannot be measured.
- [x] Compare paired reserves under the four workloads per test spec. Check shorter codec-aligned intervals on matched inputs and seeds. Keep 0.4 unless a smaller interval improves actual playback without compromising throughput, continuity or original paths. Select the earliest reserve with headroom and no additional observed starvation under pressure, retaining conservative fallback and recovery. Tighten and retest if needed.
### 2. Offer the measured start
- [ ] Update served_voice.gd, settings_screen.gd and docs/guide.md. Share the Qwen opt-in, completed-line history and original submission clock. Limit platform differences to measured thresholds. Verify both platform branches with tests/qwen-windows.test.mjs and settings fixtures, including both readers and preserved contracts.
### 2a. Keep the queue on its original clock for remote listeners
- [ ] Before phase 3, exercise two queued live lines with a delayed direct listener. In speech.gd keep normal Mac timing if the live line is shared at first PCM, using the existing listener check, even when muted. A faster desktop drain can otherwise send voice.stop early. Leave Windows and remote transports unchanged. Document and cover with a speech fixture.

### 3. Verify delivery
- [ ] Run npm test covering story changes. Check affected Relay, phone, speech and settings fixtures.
- [ ] Run .docs/tests/test-qwen-mac-start.md including real final playback and cleanup. Record results and limits there.

Decision after phase 1. All 16 streams reached 800 ms by 668 ms, with at least 549 ms remaining before subsequent deliveries. Neither larger reserve prevented a missed fill. Use just two MLX batches by the existing 90% deadline (720 ms). Retain the original adaptive fallback. Smaller intervals delayed the first playable reserve in the idle series. Keep the worker unchanged. Additional concurrent interval samples will check this conclusion. Use an isolated worktree because dev:godot restarts on writes to app/.
