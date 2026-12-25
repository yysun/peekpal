# One table for how Plane flies

## Summary

`plane/modes.gd` holds speed, engine, propeller and music for idle, work and the stunt show. `mode()` in `plane/main.gd` picks the row. The flight home ends by itself after one lap around the city. It is work, so it no longer slows to idle speed near the city, and the planes lean into a wider circle there. The stunt show now flies at working speed also when no agent works.

## Verification

- `npm test`: 49 passed, 0 failed, 1 skipped (Windows only).
- Measured on a copy of the iPhone project:

| Mode | Speed | Engine | Propeller | Lean | Music |
| --- | --- | --- | --- | --- | --- |
| Idle | 0.8 | 0.13 | 12 | 0° | Idle |
| Work | 6.2, 4.6 around a city | 1.0 | 31 | with the route | Working |
| Show | 6.2 | 1.0 | 31 | with the stunt | Airshow |
| Home, no agent working | 4.6 around the city | 1.0 | 31 | 26° | Working |
| Idle again | 0.8 | 0.13 | 12 | 0° | Idle |

- From the far side of the globe the circle is reached in 37 s and left again after one lap, 38 s later. Reaching it took 67 s before without work.
- At the start and end of all 32 stunts the wings turn 0.2° or less in one frame. Speed, engine and propeller change by at most about 1.5% of their range in one frame while the mode changes.

VR passed: all acceptance criteria complete

- One table, one place that decides: complete. `modes.gd` and `mode()`; no other code sets these by activity in Plane.
- Which mode applies when: complete. Measured for all four cases, and `home_test.gd`, `engine_test.gd` and `motion_test.gd` pass.
- Home without work equals work: complete. `home_test.gd` checks it, with a lean under 0.6 radians.
- Everything returns to idle: complete. Measured.
- Smooth stunts and changes: complete. Measured frame by frame.
- Mac and iPhone, Codex and Claude Code: complete. Both run the same scripts, and the mode does not look at the agent.
- Flight between countries as before: complete. Idle 0.8 and work 6.2 are unchanged.

VR risk: low — shared view code only, no saved data or messages, undone by one revert
VR review round: 1; reviewer: not applicable

## Notes

- Not seen or heard on a real iPhone yet.
- The tests caught one missed caller: the other three views play music through `common/host.gd`.
- `npm run test:e2e` did not run. It is due before a release.
