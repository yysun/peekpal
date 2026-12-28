# Autopilot on the iPhone

Base 6be54a7. The globe change was already in the working tree and belongs to this story. Reversible: no protocol change, no migration. Revert the commit to undo.

## Decisions

- `main.gd` keeps one flight state. `auto` only marks a trip nobody asked for, `home_stay` sets how long the planes stay (0 is one lap, as on the Mac) and `globe` whether a long idle shows the Earth. The phone sets the last two.
- The phone decides when to start, from its existing "resting" rule plus the time since the last trip. The quiet time keeps counting through an automatic trip, so the frame rate stays at 30.
- The switch is one more value in the phone's sound file. No new file.
- A lap at home takes about 30 seconds, so the timer cuts little from the circle.

## Phased Tasks

### 1. Flight rules
- [x] `app/plane/main.gd`: `globe`, `auto`, `home_stay`. Automatic trips skip the roll, flourish, fireworks and chime, and end on agent work.
- [x] `app/plane/phone_controls.gd`: any steering ends an automatic trip, tilt is ignored on a tapped one.

### 2. Phone
- [x] `experiments/iphone/phone.gd`: start automatic trips, stay 30 seconds, no globe, store the switch.
- [x] `app/plane/phone_sound.gd`, `app/plane/phone_settings.gd`: the **Autopilot** switch, fitting both orientations.

### 3. Proof and documents
- [x] `tests/phone_settings_test.gd`: the cycle, both kinds of trip, the switch and its storage, no globe.
- [x] `docs/iphone.md`, `docs/guide.md`, `CHANGELOG.md`, `.docs/README.md`.
- [x] Run `npm test` and `npm run test:e2e`.

## Verification record

AR risk: low — phone only, reversible, no protocol or migration.
AR review round: 1; reviewer: not applicable.
AR passed: no blocking architecture flaws

CR risk: low — same reason.
CR review round: 1; reviewer: not applicable.
CR fixed: an automatic trip ends on the turn itself instead of the slower busy fade, and leaves a pinched-out camera alone; rerun result passed.
