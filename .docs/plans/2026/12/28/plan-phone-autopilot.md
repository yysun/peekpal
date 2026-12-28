# Fly home and free flight on the iPhone

Base a9dc648. Commits 6be54a7 (tilt and footer) and 1dbb4d3 (globe, 30 seconds, automatic trips) belong to this story. Reversible: no protocol change, no migration. An "autopilot" value that the installed trial build may have saved with the sound levels is ignored.

## Decisions

- `main.gd` keeps one flight state. `home_stay` sets how long the planes stay (0 is one lap, as on the Mac) and `globe` whether a long idle shows the Earth. The phone sets both.
- A lap takes about 30 seconds, so the timer cuts little from the circle.
- The automatic trips are removed whole, with their switch, storage and tests. A switch without them would control nothing.

## Phased Tasks

### 1. Flight rules
- [ ] `app/plane/main.gd`: keep `globe` and `home_stay`, remove `auto`.
- [ ] `app/plane/phone_controls.gd`: ignore tilt during Fly home.
- [ ] `app/plane/phone_settings.gd`, `app/plane/phone_sound.gd`, `app/plane_view.gd`: back to how they were before the automatic trips.

### 2. Phone
- [ ] `experiments/iphone/phone.gd`: no globe, 30 seconds at home, footer. No automatic start and no switch.

### 3. Proof and documents
- [ ] `tests/phone_settings_test.gd`: `home_flight()` and `quiet_flight()`.
- [ ] `docs/iphone.md`, `docs/guide.md`, `CHANGELOG.md`, `.docs/README.md`.
- [ ] Merge the current `main`, then run `npm test` and `npm run test:e2e`.
