# Fly home and free flight on iPhone and Mac

## Summary

Plane has two states. Free flight lasts until the user asks for home, with the house on the phone or **H** on the Mac. **Fly home** then steers by itself and returns to free flight, after 30 seconds on the phone and one lap on the Mac. Neither device pulls back to the whole Earth or moves to the home city by itself any more. Zooming out by hand still shows the whole Earth.

On the phone, Fly home ignores tilt, and the plane button or a sideways drag ends it. Stunts and the airshow play on the way. Offline, the footer shows the flight home and says when a home city is missing.

The resting camera, the jump over the city and the `--linger` option are removed. A version that flew the phone home by itself after 30 quiet seconds, with an **Autopilot** switch, was built, installed and removed the same day at the user's request.

## Verification

- On 6437575, the tests this changes passed: phone settings, iPhone pairing, the desktop views and stunts (with `home_test.gd` and `city_test.gd`), the balloons and the settings.
- The full suite and the end-to-end tests have not run on this version. The user runs them separately.
- Before the desktop change, on the merge with main 7176b81, 66 tests passed and 1 failed. That one, a desktop footer of three lines, is settled: the user accepts three lines and the test allows them.

VR passed: all acceptance criteria complete

| Criterion | Evidence |
|---|---|
| Only the house starts Fly home on the phone | `quiet_flight()` in `tests/phone_settings_test.gd`: 70 seconds alone with a home city, offline |
| Tilt ignored, what ends the trip | `home_flight()`: lean, button, vertical and sideways drag |
| Held angle becomes neutral | `home_flight()` |
| Free after 30 seconds | `quiet_flight()` |
| Stunts and airshow on the way | `home_flight()` |
| No globe on the phone, pinch works, 30 FPS | `quiet_flight()` |
| Footer offline | `home_flight()` |
| The Mac stays in free flight, zoom and return | `city_test.gd`: 100 seconds alone with and without a city, then zoom out, Fly home and new work. **R** by reading the code |
| **H** as before | `home_test.gd` |

## Notes

The iPhone still runs the trial build with automatic trips until the app is built and installed again.
