# Earlier Mac Qwen playback

## Summary
Faster playback is now available for Mac Qwen, off by default. Keep the 400 ms MLX interval. Start after three batches within 1080 ms, with no more than 360 ms from the second to the third. A matching remote listener at first PCM keeps the usual queue timing. See [tuning speech](../../../../../docs/tts-tuning.md).

## Verification
VR risk: non-low — Earlier desktop playback can cause underruns or interrupt shared speech.
VR review round: 1; reviewer: reused from AR

VR passed: all acceptance criteria complete

Verified the paired traces, failed 800 ms candidate, revised timing checks, remote queue guard and cleanup. The final 16 trials showed zero missed fills, identical default and Relay timing, and 15 earlier starts. Seven of eight short lines started within one second. The selected suite passed 89 tests with six Windows skips after an intermittent mock-server failure. Physical speakers, iPhone and native Windows remain untested.

## Notes
The [paired measurements](../../../../tests/test-qwen-mac-start.md) cover English and Mandarin, short and long, with four Ollama workloads on an M5. Warm short starts averaged 707 ms, down from 1134 ms. The rejected 800 ms start missed 71 fills during a stall. A new stall after playback starts can still interrupt speech. The original development watcher remained active while separate iPhone work triggered viewer reloads. Local branch only.

- AR risk: non-low — shared timing and GPU contention. AR review round: 3; reviewer: reused. AR passed: no blocking architecture flaws.
- SA risk: non-low — a subsequent line can interrupt a delayed phone. SA review round: 3; reviewer: reused. SA passed: no blocking scenario gaps.
- CR risk: non-low — stalls can exhaust the buffer. CR review round: 2; reviewer: reused. CR passed: no major findings.
