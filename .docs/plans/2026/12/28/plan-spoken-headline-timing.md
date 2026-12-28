# Plan: spoken headline timing

Requirements: [req-spoken-headline-timing.md](../../../../reqs/2026/12/28/req-spoken-headline-timing.md). Git base: `3b0abef`.

Risk: low. The rules live in one delivery function on the desktop, nothing is persisted, and each commit can be reverted alone.

## Decisions

- `speech.reading()` says whether this Mac still reads a live headline. It gives up after 12 s without new sound, so a dead voice cannot freeze the screen until its 90 s timeout.
- `host.advance_delivery()` stays the only place that decides what shows. It keeps the queue in order and decides which headline gets a voice.
- `host.follow_turn()` waits for delivery. The 30 s limit keeps a busy project from holding the window. What still waits then is lost, as before. A folder the user opens by hand switches at once.

## Phased Tasks

### 1. Models stay loaded

- [x] `story.gd`: `keep_alive` 10m, with fixtures.
- [x] `speech.gd`: open Qwen in `configure` when it is the engine in use and this Mac listens.
- [x] Test: loads with the window, one server across a switch, none for Kokoro, system or voice off.
- [x] Time message to first sound with the real Ollama and Qwen, old code against new.

### 2. Voice and headline in step

- [x] `speech.gd`: `reading()`. `host.gd`: hold, voice for the newest and for questions, switch waits.
- [x] Tests for hold, order, questions, silent voice, voice off and the switch limit.
- [x] Guide and changelog.

E2E: [test-spoken-headline-timing.md](../../../../tests/test-spoken-headline-timing.md)

Phase 1 committed as `868d76a`. Its focused tests passed; the full suites ran on both phases together.
