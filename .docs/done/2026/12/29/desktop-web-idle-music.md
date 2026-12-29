# Idle music on Mac and live web

## Summary

The Mac shares the iPhone fade calculation across all four views. The private web viewer follows active task counts independently of animation and narration. Both players keep music quiet through idle updates and raise it when work resumes.

## Verification

VR risk: non-low — shared music playback must preserve iPhone behavior, speech ducking and replay silence.
VR review round: 1; reviewer: reused
VR passed: all acceptance criteria complete

1. All four packaged Mac views and eight rendered browser samples confirmed the 50% and 5% levels, five-second fades and recovery when work resumed.
2. Both agents, overlapping and short tasks, expiry, questions, feed gaps and reconnects passed. View and track changes preserved timing.
3. Playback checks preserved mute, speech ducking, effects, hidden-tab silence, silent Mac replay, track rotation and manual airshow volume.
4. The rebuilt private viewer includes the fade. The public demo excludes it. Recordings and effects remain unchanged. iPhone regression checks passed.

All plan tasks are complete. The branch suite passed 194 tests with one Windows-only skip. No production deployment, physical speaker trial or physical iPhone retest was performed.

## Notes

The current private viewer ships in `web/relay/public/plane.html`. Existing hosted copies need that updated file before listeners will hear the change.
