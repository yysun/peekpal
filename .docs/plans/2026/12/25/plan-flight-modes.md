# Plan: one table for how Plane flies

Requirements: [req-flight-modes](../../../../reqs/2026/12/25/req-flight-modes.md). Git base: `2506b3d`.

## Decisions

- `plane/modes.gd` holds the table, one row for each mode. `mode()` in `plane/main.gd` is the only place that picks one. Mac and iPhone share both files.
- Each plane eases its own copy of the row, so a change never jumps. Turns get no number: the lean already follows from speed and the bend of the route.
- The circle around a city is wider (28 instead of 20) and its speed limit higher (4.6 instead of 2.5), so that the lean shows. The quiet view from far away uses the same circle at idle speed.
- The stunt show flies at working speed, also when no agent works. It used idle speed before.

Low risk: no saved data, messages between devices or settings change, and one revert undoes it.

## Phased Tasks

### 1. One table

- [x] Add `plane/modes.gd`. Let `plane.gd`, `engine.gd`, `music.gd`, `main.gd` and `plane_view.gd` use it. The other views call the same music function from `common/host.gd`. Remove `WORK`, `GLIDE` and `busy`.
- [x] Widen the circle in `earth.gd`.

### 2. Proof and documents

- [x] Extend `home_test.gd`: home without work has the speed, engine and music of work. Adapt `engine_test.gd`, `demo.gd` and `stunt_show.gd`.
- [x] Measure speed, engine, propeller, lean and music in each mode.
- [x] Update `docs/skill.md`, `docs/iphone.md`, `.docs/README.md` and `CHANGELOG.md`.
