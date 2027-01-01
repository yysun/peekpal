# Earlier Qwen speech on Apple silicon

Someone listening for a short update waits for several MLX batches even on a fast Mac. A fast first batch may precede a stall when another job starts. Prefer continuous speech to a faster start. Aim for warm short starts under one second where delivery permits.

- [x] Benchmark installed Qwen on Apple silicon. Compare current buffering and 0.8, 1.2 and 1.6 s on identical streams across English and Mandarin, short and long, with Ollama unloaded, idle, generating and starting at playback. Report first PCM, start, synthesis pace, underruns, GPU and memory pressure. Assess shorter MLX intervals for latency, throughput and continuity.
- [x] Use measured results for Mac Qwen under the existing default-off Faster playback switch. Demonstrate the gain and check for additional starvation under load. Preserve the original default, warning, next-line scope and slowdown protection.
- [x] Keep both readers, privacy, cancellation, pause/resume, engine changes, Windows thresholds, Relay and phone playback intact. Run npm test and real-model playback, restore Ollama, keep the live viewer running and clean up.
- [x] Document thresholds, before/after results and limits. Local commits only.

Change docs/guide.md for Mac. Extend qwen-adaptive-start only where it excluded Mac. Its Windows decisions remain current. No new preference, service, model, wire format or platform telemetry in the app. No outstanding product questions.
