# Project headline cues

## Summary
The desktop uses Plane’s repository comparison for both display and speech. The first implementation skipped repeated names. In a two-line Mandarin trial the second recording lacked the displayed name. The user chose to hear it every time. The final implementation removes the timer and answer flags.

## Verification
- AR risk: low — reversible presentation with existing activity and sharing boundaries. AR review round: 4; reviewer: not applicable. AR passed: no blocking architecture flaws
- SA risk: low — shared desktop rule. SA review round: 4; reviewer: reused. SA passed: no blocking scenario gaps
- CR risk: low — checked same-scan activity, queued answers, consecutive updates, stale work, questions, mute, shared text and replay. CR review round: 3; reviewer: not applicable. CR passed: no major findings
- On macOS, Godot 4.8, npm test -- --since 3a3612f ran 148 checks. 140 passed, seven Windows checks skipped and one model-choice restart check timed out. All three tests in tests/choice.test.mjs passed separately. Earlier timeouts in log and settings and a minimized startup assertion passed on isolated reruns.
- Both readers, generated summaries and Qwen requests passed in tests/chat_voices.gd. Inspected a running Plane at 860 × 484. Listened to two consecutive Mandarin recordings through the desktop queue and installed Qwen engine. Both began with PeekPal. The isolated audio fixture reported an ObjectDB cleanup warning on exit before and after the fix.
- VR risk: low — acceptance covered by desktop fixtures, rendering and audio. VR review round: 1; reviewer: not applicable.
- VR passed: all acceptance criteria complete

## Notes
Voice uses the selected folder name for nested projects to keep the parent name out of shared audio. Shared headline text stays unchanged. No physical phone or Windows checks. Implementation commits 07fdb41, 222da56 and f1972b8. Concurrent startup changes excluded.
