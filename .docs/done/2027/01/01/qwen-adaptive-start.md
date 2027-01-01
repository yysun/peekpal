# Windows Qwen adaptive start

## Summary
Settings → Voice → Qwen now offers Faster playback on Windows. It defaults to Off and takes effect on the next line. The user chose explicit opt-in after the paired trial showed a delay versus continuity trade-off. The original timing remains in use for Relay.

## Verification
VR passed: all acceptance criteria complete.

Windows tests passed 136, skipped 32, failed 0. Both readers and the settings fixtures covered default-off behavior, persistence, reset, line isolation and recovery. Five default-mode GPU streams matched the original playback and Relay timing, including 52 missed fills in both players on one sudden-load trial.

Enabled warm playback averaged 250 ms earlier. The documented opt-in risk remains. One forced load caused 237 missed fills versus zero in the control. Dummy audio cannot establish audible pause counts. No physical speaker, phone or native Mac verification.

## Notes
See the [paired trials and check scenarios](../../../tests/test-qwen-adaptive-start.md) and [implementation milestones](../../../plans/2027/01/01/plan-qwen-adaptive-start.md). Godot 4.8 ran headlessly on Windows with Qwen TTS 1.7B and Ollama Qwen 27B.

Independent reviews covered timing under contention, delayed status delivery, Relay isolation and the effect of settings on pending lines. The rounds below cover the final opt-in revision.

- AR risk: non-low — local playback and Relay share audio. AR review round: 2; reviewer: reused. AR passed: no blocking architecture flaws.
- SA risk: non-low — sudden GPU contention can interrupt playback. SA review round: 2; reviewer: reused. SA passed: no blocking scenario gaps.
- CR risk: non-low — the preference must reach the live player. CR review round: 1; reviewer: reused. CR passed: no major findings.
- VR risk: non-low — timing gains must preserve the original default. VR review round: 1; reviewer: reused.
