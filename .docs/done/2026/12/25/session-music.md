# One score per session
The first Plane load picks a score for the process. Only its tracks run. Jazz Airshow replaces the activity mix for the show.

## Verification
CR risk: low — local music and existing resource paths.
CR review round: 1; reviewer: not applicable
Reviewed b05e427 through 4491284 including changed rotation guarantees and sound test isolation.
CR passed: no major findings

Node 22.23.4, Godot 4.8 headless on macOS. After isolating settings and measuring a full beat, npm test passed 45, skipped the Windows-only case. No device playback test.

VR risk: low — no persisted or public changes.
VR review round: 1; reviewer: not applicable
- Complete. Both scores appeared across 16 unforced launches. Engine tests kept each score through Voyage and back.
- Complete. Both mood cycles passed for each score. Seven existing assets unchanged. New 30-second loop checked by ear across the seam.
- Complete. Captured audio, interrupted fades, show return, mute, replay, formation and imported resource checks passed. A 125-second simulated show retained the jazz cue through an activity change.
VR passed: all acceptance criteria complete

## Notes
The 32 stunts share one cue. Q still toggles a show. No queue of separate shows was added.
