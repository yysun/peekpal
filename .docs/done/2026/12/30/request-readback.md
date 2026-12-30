# Request readback

## Summary
Desktop Plane, Voyage and Living Type acknowledge eligible live requests in gold and optionally speak the line locally. This is a receipt from PeekPal. A separate model request keeps it out of the story, shared headlines and replay. Existing visibility controls apply. Kart keeps its cue.

## Verification
Godot 4.8 on macOS. The selected tests passed 133 checks and skipped three Windows checks. The [scenarios](../../../tests/test-request-readback.md) ran through synthetic Codex and Claude Code logs, a loopback completion server and a voice spy. Verified the final restriction survived preview clipping, stale replies were dropped, and rejected agent generation cleared visible receipts. Restart checks preserved the cached story. In a 960 × 600 Metal viewer, all three views showed the complete gold line after tightening wrapping in Voyage.

AR risk: non-low — private request text, speech and display.
AR review round: 3; reviewer: reused
AR passed: no blocking architecture flaws

SA passed: no blocking scenario gaps. Added checks for short corrections, open questions and ambiguous scan order.

CR risk: non-low — model requests and restored private stories.
CR review round: 3; reviewer: reused
CR passed: no major findings

VR risk: non-low — private request handling, speech and display.
VR review round: 1; reviewer: reused

All four criteria have supporting evidence from the reader and loopback fixtures, desktop voice checks, viewer inspection, cancellation tests and restart coverage. All AP tasks are complete. The selected suite passed 133 tests with three Windows skips. Real-model wording quality remains unverified, consistent with the plan.

VR passed: all acceptance criteria complete

## Notes
One extra local generation per eligible request. The viewer gives up after eight seconds. A shared GPU may still delay other work. No real device or live model quality trial. The requested development viewer started in Plane and logged unexpected NUL character warnings during startup.
