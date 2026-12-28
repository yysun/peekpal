# Autopilot on the iPhone

> Later on 28 December 2026 the user had the automatic trips and the **Autopilot** switch removed. What remains: Fly home from the button for 30 seconds, tilt ignored on the way, and no globe on the phone.

## Summary

Left alone for 30 seconds, the phone flies home by itself, stays for 30 seconds, flies on and repeats. These trips are calm, and tilt, drag, the plane button or new agent work ends them. A tapped **Fly home** ignores tilt and also stays for 30 seconds. **Autopilot** in the phone's settings turns the automatic trips off. The phone no longer pulls back to the whole Earth by itself. The Mac is unchanged.

## Verification

- `npm test`: 64 passed, the Windows deployment check skipped. `npm run test:e2e`: 4 passed.
- An earlier full run, beside the end-to-end tests on a busy computer, had two failures. The view test ran into its time limit and passed alone. The Qwen loading test started its server twice, failed once more alone, then passed 3 of 3 both here and on the base commit. It is intermittent and still open.

VR passed: all acceptance criteria complete

| Criterion | Evidence |
|---|---|
| Home after 30 quiet seconds | `autopilot()` in `tests/phone_settings_test.gd`, offline. The rule does not look at the connection |
| Free 30 seconds after arrival, repeating | Same test, for an automatic and a tapped trip |
| Calm automatic trip, full tapped trip | Same test: no sounds and no roll, then "home" and "arrive" |
| What ends each trip | Same test for tilt, button and work, `home_flight()` for a tapped trip and drag. A drag on an automatic trip takes the same path as tilt |
| Stunts and airshow | Both tests |
| Switch, storage, Forget Mac | `autopilot()` and the Forget steps |
| When none starts | Tested for settings and no city. Pairing code and airshow by reading the code |
| No globe, pinch still works | `autopilot()` |
| 30 FPS | `autopilot()` |
| Mac unchanged | `home_test.gd` and `city_test.gd` |

## Notes

Not installed on an iPhone, and the new settings row was checked for fit in both orientations but not looked at. Watch on the device whether repeated visits are pleasant on a desk, and whether a handheld phone is ever still enough to start one.
