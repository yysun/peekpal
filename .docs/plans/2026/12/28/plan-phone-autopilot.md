# Fly home and free flight on iPhone and Mac

Base a9dc648. Commits 6be54a7 (tilt and footer) and 1dbb4d3 (globe, 30 seconds, automatic trips) belong to this story. Reversible: no protocol change, no migration. An "autopilot" value that the installed trial build may have saved with the sound levels is ignored.

## Decisions

- `main.gd` keeps one flight state. `home_stay` sets how long the planes stay: 0 is one lap, as on the Mac, and the phone sets 30 seconds.
- The idle globe goes away whole on both devices: the resting camera, the jump over the city, the `--linger` option and the `globe` switch that only the phone used. Quiet time stays, for the phone's frame rate.
- A lap takes about 30 seconds, so the timer cuts little from the circle.
- The automatic trips are removed whole, with their switch, storage and tests. A switch without them would control nothing.

## Phased Tasks

### 1. Flight rules
- [x] `app/plane/main.gd`: keep `home_stay`, remove `auto`.
- [x] `app/plane/phone_controls.gd`: ignore tilt during Fly home.
- [x] `app/plane/phone_settings.gd`, `app/plane/phone_sound.gd`, `app/plane_view.gd`: back to how they were before the automatic trips.

### 2. Phone
- [x] `experiments/iphone/phone.gd`: 30 seconds at home, footer. No automatic start and no switch.

### 3. Proof and documents
- [x] `tests/phone_settings_test.gd`: `home_flight()` and `quiet_flight()`.
- [x] `docs/iphone.md`, `docs/guide.md`, `CHANGELOG.md`, `.docs/README.md`.
- [x] Merge the current `main`, then run `npm test` and `npm run test:e2e`.

### 4. The same on the Mac
- [x] `app/plane/main.gd`, `app/plane/view.gd`, `app/plane/earth.gd`, `app/plane/city.gd`: remove the idle globe and the jump.
- [x] `tests/city_test.gd`: a long quiet stays in free flight, zooming out works, and work or Fly home brings the camera back.
- [x] Guides, changelog and index. Run the tests this changes. The user runs the full suite and end-to-end tests separately (decided 28 December 2026).

## Verification record

AR risk: low — phone only, reversible, mostly removes code.
AR review round: 1; reviewer: not applicable.
AR passed: no blocking architecture flaws

CR risk: low — same reason.
CR review round: 1; reviewer: not applicable.
CR passed: no major findings

Milestone f0fafe1, merged with main 7176b81 in 9d5c427. The full suite and the end-to-end tests ran on that merge.

Desktop, milestone 6437575:

AR risk: low — reversible, removes code, nothing stored or sent changes.
AR review round: 2; reviewer: not applicable.
AR passed: no blocking architecture flaws

CR risk: low — same reason.
CR review round: 2; reviewer: not applicable.
CR passed: no major findings

The full run on 6437575 was stopped at the user's request before any test finished.
