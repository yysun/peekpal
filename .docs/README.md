# Docs index

Code is the truth for behavior. Dated records under `reqs/`, `plans/` and `done/`, and the specs in `tests/`, are history: confirm their rules against the code and the living docs below.

PeekPal is one Godot app with a Node launcher, in `skills/peekpal/`. It runs as an agent skill or through `npx`.

## Overview

| Area | Covers | Living doc | Status |
|---|---|---|---|
| Overview | What PeekPal is, the four views, installation, first use, privacy | [README](../README.md), [简体中文](../README.zh-CN.md) | current |

## Skill · `skills/peekpal/`, `skill-tests/`

| Area | Covers | Living doc | Status |
|---|---|---|---|
| Use | Switching views, installation, exact workspace, which chats count, commit effects, replay, usage · `SKILL.md`, `scripts/live.mjs`, `scripts/runtime.mjs`, `inventory.cs` | [Skill](../docs/skill.md) | current |
| Flight and sound | Plane stunts and airshow, one table for idle, work and show, engine, wind, [four short sounds](done/2026/12/25/plane-sounds.md), scores that follow activity in every live view · `plane/modes.gd`, `plane/stunts.gd`, `plane/engine.gd`, `plane/music.gd`, `plane/cues.gd`, `common/host.gd` | [Switch views](../docs/skill.md#switch-views) | current |
| Soundtrack | Nine tracks across three sets, equal startup odds and two-set cooldown · `plane/music.gd` | [Orchestral](../docs/orchestral.md), [Jazz Funk](../docs/jazz-funk.md), [Retro Synth](../docs/retro-synth.md) | current |
| Cities | City dots and labels, home marker, idle flight and Fly home · `plane/city_marks.gd`, `plane/city.gd`, `plane/main.gd` | [Fly home](../docs/skill.md#fly-home) | current |
| Settings | Home city picker and time-zone default, volumes, headline language, which messages show, key list, what is saved · `common/settings.gd`, `common/settings_screen.gd`, `plane/city.gd` | [Settings](../docs/skill.md#settings) | current |
| Local headlines | Optional Ollama stories from Codex and Claude Code chats, what is sent, storage per project and account · `common/ollama.gd`, `common/story*.gd` | [Local headlines](../docs/skill.md#local-headlines) | current |
| Spoken headlines | Kokoro, Qwen and system voices, the shared voice server, setup, privacy · `common/speech.gd`, `common/served_voice.gd`, `common/streamed_sound.gd`, `common/voices.gd`, `scripts/voice_server.py` | [Spoken headlines](../docs/skill.md#spoken-headlines) | current |
| Terminal command | `npx github:yysun/peekpal`, versions · root `package.json`, `scripts/live.mjs` | [From a terminal](../docs/skill.md#from-a-terminal) | current |
| Development | Direct editing without a build, shared scripts in `common/`, demo, view check, tests, stunt recording · `skill-tests/` | [Development](../docs/skill.md#development), [Record the Plane stunts](../docs/reference.md#record-the-plane-stunts) | current |

## Experiments

| Area | Covers | Living doc | Status |
|---|---|---|---|
| iPhone | Native Wi-Fi trial, manual stunts, flight home, uncommitted changes, music and spoken headlines · `experiments/iphone/`, `common/iphone/` | [Pair iPhone, reconnect and control audio](../docs/iphone.md) | current |

## Older paths

Dated records keep the paths of their time. The server, its CLI and its four viewers were removed after 1.0.0 on 24 December 2026, because the skill does the same work without them. Tag `1.0.0` has their code and documents.

| In the records | Now |
|---|---|
| `skills/peekpal/location/` | macOS and Windows location helpers removed in 3.2.0. See [Home settings](../docs/skill.md#settings) |
| `skills/peekpal/plane/` tracks `WindowSeat.ogg`, `GreenLights.ogg`, `JazzAirshow.ogg` | retired in 3.2.0. See the [current soundtrack](../docs/skill.md#switch-views) |
| `server/`, or before 1.0.0 `bin/`, `src/`, `prompts/`, `test/`, `e2e/`, `fixtures/` | removed |
| `clients/`, or before 1.0.0 `godot/`, `godot-space/`, `godot-kart/`, `godot-plane/` | removed. The same views are in `skills/peekpal/` |
| `serve`, `watch`, `export`, `report`, `/stories`, `/history`, `usage.sqlite` | removed |
| `docs/terminal.md` | [From a terminal](../docs/skill.md#from-a-terminal) |
| `npm run test:skill` | `npm test` |
| `npm run show:godot`, `skill-tests/show.mjs` | `npm run demo`, and `npm run test:e2e` for all four views |
| `godot-views/`, `godot-common/`, `scripts/build-skill.sh` | `skills/peekpal/`, edited directly |

## Not yet covered

- **ChatGPT-hosted chats:** why the integration was removed, and what to prove before trying again. See the [trial record](done/2026/12/23/chatgpt-trial.md).
- **Product principles:** one project per screen, all workstreams visible, settled text stays still. See the [live project stories requirements](reqs/2026/12/16/req-live-project-stories.md), partly superseded.
- **Visual design:** why the viewers look as they do, and which looks were tried and dropped. See the reconstructed requirements for [Living Type](reqs/2026/12/23/req-living-type.md) and [Voyage](reqs/2026/12/23/req-voyage.md), and the [design folder](../design/).
