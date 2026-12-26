# Plan: headline and voice settings, regrouped

Requirements: [req-headline-settings](../../../../reqs/2026/12/26/req-headline-settings.md). Git base: `bf493a3`.

Low risk: one screen, easy to undo, no change to saved data. No separate E2E spec, as the settings and speech tests already drive the real window.

## Decisions

- Both pages stay in `settings_screen.gd`. The switch still calls `host.set_voice`, as **V** does.
- **V** uses the short notice that **M** already has.
- Tests find pages by name, not by number.

## Phased Tasks

### 1. The screen

- [x] `app/common/settings_screen.gd`: page order, both pages, disabled Language, hidden Read aloud, shared notice.
- [x] `app/common/host.gd`: the notice for **V**.

### 2. Evidence and docs

- [x] `tests/settings_test.gd`, `tests/speech.test.mjs`: page order, hidden and disabled states, the notice.
- [x] Look at both pages as rendered and replace `docs/voice-settings.png` and `docs/headlines-settings.png`.
- [x] `docs/guide.md`, both READMEs, `CHANGELOG.md`.

## Evidence, 26 December 2026

- `npm test`: 51 tests, 50 passed, 0 failed, 1 for Windows only.
- Rendered in Plane on an M5 Mac: Headlines with and without a model, Voice with Kokoro and in its fullest state (Qwen, voice off on this Mac, iPhone button), and the notice.
