# Plan: settings screen, first part

Requirements: [req-settings](../../../../reqs/2026/12/25/req-settings.md). Git base: `75b2094`.

## Scope

The user chose a first part on 25 December 2026: the screen, saved Main, Music and Sound effects volumes, the home choice and the key list. Messages followed the same day, as phase 4. **Graphics stays open** in the requirements and gets no empty place on the screen.

## Decisions

- **One owner of settings.** `common/settings.gd` belongs to the host, which outlives views. The keys and the screen call the same functions, so they cannot disagree.
- **Saved file:** `settings.json` beside the other saved choices, written by the same private-file code. It holds a version and only the values that the user changed. Untouched settings follow later defaults, and names from a newer version are kept.
- **A picked city is saved by name,** such as "Montreal, Canada", and looked up in a list shipped with the app. The list has the cities of the tz database plus large cities that share a zone, as those are why someone would pick.
- **Home choice acts in `plane/city.gd`,** the only place that decides where home is. H and idle flight already share it.
- **Input:** a full-window control takes the mouse, and the screen takes keys before views and replay see them. Views need no change.
- **Volumes move in steps of 10%,** as the keys do.

One-way change: the saved format. The user chose this part knowing that it starts here.

Main risk: keys or clicks reach the view behind the screen. The test sends them through the real window.

## Phased Tasks

### 1. Settings that last

- [x] `common/settings.gd`: defaults, validation per value, delayed save, reset. The host loads it and saves at exit.
- [x] `plane/engine.gd`, `plane_view.gd`: three volumes and mute from settings, same sound as before by default.
- [x] `plane/city.gd`, `plane/cities.gd`: automatic, time zone or picked city. A change applies during a flight.

### 2. The screen

- [x] `common/settings_screen.gd`: gear button at the bottom right (moved there at the user's request), Escape, pages Home, Sound and Controls, reset with one confirmation, a line when saving fails.
- [x] `common/replay.gd`: Escape belongs to replay while one runs or loads.

### 3. Evidence and docs

- [x] `skill-tests/settings_test.gd`, `settings.test.mjs`: real key and mouse events in all four views, restart, damaged file, unwritable folder.
- [x] Look at each page as rendered.
- [x] `docs/skill.md`, both READMEs, `SKILL.md`, `CHANGELOG.md`.

### 4. Messages

Two guards: the log reader keeps the words of messages and labels to itself unless they are on, as before, and one shared switch per kind decides what is drawn, in live view and replay. A replay can hold labels from before they were turned off, so the reader alone is not enough.

- [x] `common/settings.gd`, `common/settings_screen.gd`: three settings and their page.
- [x] `common/session.gd`, `common/host.gd`: the environment variable or the settings decide, also for chats already being read.
- [x] `common/activity.gd`, `common/tool_label.gd`, `plane/pops.gd`, `kart/`, the views: hide each kind, and what is already on screen.
- [x] Tests in all four views, a rendered look, and docs.

## Evidence, 25 December 2026

- Every test file passed on macOS. One Windows-only test is skipped there. `claude-story.test.mjs` failed once while another full test run shared the computer, as a turn counts as unknown after 30 seconds, and passed twice alone.
- Pages and the bottom row were looked at as rendered in Plane, and the screen in Living Type.
- Replay slider: 300 to 220 wide, to make room for the gear at the right.
- Not verified: anything on Windows, the device location request itself, and how the sound mix is heard. Levels were measured.
- The review was done by the author, not by a separate reviewer.
