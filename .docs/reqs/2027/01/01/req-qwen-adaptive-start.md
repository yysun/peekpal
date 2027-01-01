# Windows Qwen playback
Short headlines wait for several batches even on a fast GPU. Start desktop speech sooner when the current line is arriving fast enough. Keep more sound in reserve on slower lines.

- [x] On Windows, Voice settings show Faster playback only for Qwen and explain that a busy GPU can cause pauses. The setting is off by default, including missing, invalid and reset preferences. It persists across restarts and engine switches without enabling speech.
- [x] Default and disabled playback match the original timing. An explicit opt-in applies to subsequent lines, without restarting current speech. For both Codex and Claude Code, fast Windows Qwen can then start with 960 ms of audio or catch up at 1920 ms. Completed lines can start immediately.
- [x] Measure each request independently. A slow completed line temporarily suppresses early starts until delivery recovers. Queuing, delayed status delivery, hold and reconnect cannot make an old request look fast. Cancellation and replacement discard previous audio. Other engines and Mac retain their start rules.
- [x] Relay retains the existing adaptive start and completion rules, including muted desktop playback.
- [x] Demonstrate earlier warm playback when enabled and verify the original default under pressure. Preserve and disclose the observed sudden-load gap as an opt-in trade-off.

One optional local boolean. No model, wire format, access or reader changes. Only the Voice guidance in docs/guide.md changes. No prior story is superseded.

Mac exclusion superseded by qwen-mac-start. Windows behavior remains current.
