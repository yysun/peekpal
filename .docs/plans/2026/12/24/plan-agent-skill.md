# Package PeekPal Plane for Codex

Base `0f871ea`. Include the existing untracked godot-views/plane trial and its godot/e2e.mjs dispatch. The separate desktop story and original viewer stay untouched.

## Phased Tasks

1. [x] Probe local Desktop headers, size and Godot runtime signature. Proceed if session identity, workspace and creator can be checked directly and a signed runtime is available. Keep experimentation under one hour using isolated logs.
2. [x] Package the viewer folder as the peekpal skill with a macOS launcher. Use a signed Godot 4.8 app or obtain the official signed release in a private cache. Verify before execution. Launch once per physical workspace and Codex home, with readiness feedback. No persistent session index or network service.
3. [x] Discover local JSONL files, check all candidate headers for exact project and consistent ownership before reading eligible events. Follow appends independently, qualify turn IDs by session, keep progress distinct, handle partial records and clear withdrawn sessions. Bound startup work off the render thread. Preserve Plane effects and single-file testing.
4. [x] Restore Plane replay controls on user request. Feed them timestamped eligible events held in memory for at most a week, use the same privacy rules as live and clear playback on ownership change.
5. [x] Exercise package installation, viewer E2E and motion, suite regressions and live observation. Document scope, privacy and recovery. Remove the installed skill to roll back. No schema changes.
6. [x] User requested shared code for future viewers. Keep one source in godot-common and materialize res://common for development and skill packaging. Verify no links or checkout dependency. Leave existing unrelated viewers intact.

The user requested a development link after testing the standalone install. The local skill now resolves to .agents/skills/peekpal, while the standalone package still contains regular files. The prior installation was backed up outside the skills folder.

AR passed: no blocking architecture flaws. CR passed: no major findings after the replay withdrawal and echo filtering fixes. VR incomplete: no pristine Mac trial or second real thread with failure and retry. The installed viewer saw ten eligible sessions. Fixtures covered the later session case, two CODEX_HOME variants, nine active turns, collisions, withdrawal and replay. Godot 4.8 motion checks and viewer E2E passed. Unit tests passed 58/58, terminal E2E passed 6/6 on port 24893 because 4321 was occupied.

## Four-view extension

1. [x] Put skill metadata and launcher in .agents/skills/peekpal. Keep the user link. Stage a single Godot project from existing viewer sources and common resources. Bound the feasibility check to an isolated import and load of real models, shaders and scenes. Verify source and package runtime paths.
2. [x] A persistent host owns one project reader and replay timeline. The window picker swaps the visual scene, restores active turns and replay state, and accepts only the four named views from a local per-window request file. No persistent preferences, new ports or changes to the history format.
3. [x] Test switching in live and paused replay, verify the skill launch, package, original entry points and docs.

The packaged scene passed live and paused switching with two fixture sessions. All four standalone viewer E2Es passed. The linked skill switched the same running project window across all four views. The common host owns view changes and replay owns live headline restoration.
