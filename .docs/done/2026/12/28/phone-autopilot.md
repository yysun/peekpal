# Fly home and free flight on the iPhone

## Summary

The phone has two states. Free flight lasts until the user taps the house. **Fly home** then steers by itself, ignores tilt, stays for 30 seconds and returns to free flight. The plane button or a sideways drag ends it early, and stunts and the airshow play on the way. The phone no longer pulls back to the whole Earth by itself. Offline, the footer shows the flight home and says when a home city is missing. The Mac is unchanged.

A version that flew home by itself after 30 quiet seconds, with an **Autopilot** switch, was built, installed on the iPhone and removed the same day at the user's request.

## Verification

- `npm test` on the merge with main 7176b81: 66 passed, 1 failed, the Windows deployment check skipped. `npm run test:e2e`: 4 passed.
- The failure is outside this story. In `tests/settings_test.gd` (check 33) the desktop footer wraps to three lines. It passed 3 of 3 on d75e051 and fails on some runs on main and here. Between those commits the music rotation gained longer genre names, such as "Impressionist Piano", and the first track is random. This story does not change that text. Still open.

VR passed: all acceptance criteria complete

| Criterion | Evidence |
|---|---|
| Only the house starts Fly home | `quiet_flight()` in `tests/phone_settings_test.gd`: 70 seconds alone with a home city, offline |
| Tilt ignored, what ends the trip | `home_flight()`: lean, button, vertical and sideways drag |
| Held angle becomes neutral | `home_flight()` |
| Free after 30 seconds | `quiet_flight()` |
| Stunts and airshow on the way | `home_flight()` |
| No globe, pinch works, 30 FPS | `quiet_flight()` |
| Footer offline | `home_flight()` |
| Mac unchanged | `home_test.gd` and `city_test.gd`, run by `tests/package.test.mjs` |

## Notes

The iPhone still runs the trial build with automatic trips until the app is built and installed again. The switch it may have saved is ignored afterwards.
