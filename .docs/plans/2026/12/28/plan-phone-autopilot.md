# Fly home and free flight on the iPhone

Base a9dc648. Commits 6be54a7 (tilt and footer) and 1dbb4d3 (globe, 30 seconds, automatic trips) belong to this story. Reversible: no protocol change, no migration. An "autopilot" value that the installed trial build may have saved with the sound levels is ignored.

## Decisions

- `main.gd` keeps one flight state. `home_stay` sets how long the planes stay (0 is one lap, as on the Mac) and `globe` whether a long idle shows the Earth. The phone sets both.
- A lap takes about 30 seconds, so the timer cuts little from the circle.
- The automatic trips are removed whole, with their switch, storage and tests. A switch without them would control nothing.

## Phased Tasks

### 1. Flight rules
- [x] `app/plane/main.gd`: keep `globe` and `home_stay`, remove `auto`.
- [x] `app/plane/phone_controls.gd`: ignore tilt during Fly home.
- [x] `app/plane/phone_settings.gd`, `app/plane/phone_sound.gd`, `app/plane_view.gd`: back to how they were before the automatic trips.

### 2. Phone
- [x] `experiments/iphone/phone.gd`: no globe, 30 seconds at home, footer. No automatic start and no switch.

### 3. Proof and documents
- [x] `tests/phone_settings_test.gd`: `home_flight()` and `quiet_flight()`.
- [x] `docs/iphone.md`, `docs/guide.md`, `CHANGELOG.md`, `.docs/README.md`.
- [x] Merge the current `main`, then run `npm test` and `npm run test:e2e`.

## Verification record

AR risk: low — phone only, reversible, mostly removes code.
AR review round: 1; reviewer: not applicable.
AR passed: no blocking architecture flaws

CR risk: low — same reason.
CR review round: 1; reviewer: not applicable.
CR passed: no major findings

Milestone f0fafe1, merged with main 7176b81 in 9d5c427. The full suite and the end-to-end tests ran on that merge.
